import OSLog
import UIKit
import Combine
import SwiftUI

// Root coordinator — manages auth state and main tab navigation
@MainActor
final class AppCoordinator: ObservableObject {
    @Published var currentUser: User?
    // True until the saved session has been checked, so the login page doesn't flash on launch
    @Published private(set) var isRestoringSession = true
    @Published var isShowingAddTransaction: Bool = false

    private let authRepository: AuthRepository = AuthRemoteRepository()

    var transactionRepository: TransactionRepository {
        TransactionLocalRepository()
    }
    var budgetRepository: BudgetRepository {
        BudgetLocalRepository()
    }

    init() {
        Task { await checkSession() }
        NotificationCenter.default.addObserver(
            forName: .authCallbackReceived,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.checkSession()
            }
        }
    }

    private func checkSession() async {
        defer { isRestoringSession = false }
        currentUser = try? await authRepository.currentUser()
        if let user = currentUser {
            await RealtimeManager.shared.subscribe(userId: user.id)
            await SyncManager.shared.startBackgroundSync()
        }
    }

    func handleSignIn(_ user: User) {
        currentUser = user
        Task {
            await RealtimeManager.shared.subscribe(userId: user.id)
            await SyncManager.shared.startBackgroundSync()
        }
    }

    func handleSignOut() {
        currentUser = nil
        APIClient.shared.clearCache()   // cached responses belong to the previous user
        Task {
            await SyncManager.shared.stopSync()
            await RealtimeManager.shared.unsubscribe()
        }
    }
}

struct AppCoordinatorView: View {
    @StateObject private var coordinator = AppCoordinator()

    var body: some View {
        if coordinator.isRestoringSession {
            SplashView()
        } else if coordinator.currentUser == nil {
            AuthFlow(coordinator: coordinator)
        } else {
            MainTabView(coordinator: coordinator)
        }
    }
}

struct AuthFlow: View {
    @ObservedObject var coordinator: AppCoordinator
    @State private var showSignUp = false

    var body: some View {
        if showSignUp {
            SignUpView(
                onSignUp: { user in
                    coordinator.handleSignIn(user)
                },
                onShowLogin: { showSignUp = false }
            )
        } else {
            LoginView(
                onSignIn: { user in
                    coordinator.handleSignIn(user)
                },
                onShowSignUp: { showSignUp = true }
            )
        }
    }
}

enum ScanButtonMetrics {
    // Lifts the button so about half of it sits above the tab bar
    static let bottomOffset: CGFloat = 14
    // Transparent icon so only the raised button shows above the "Scan" label
    static let blankTabIcon = UIGraphicsImageRenderer(size: CGSize(width: 28, height: 28)).image { _ in }
}

enum MainTab: Hashable {
    case dashboard, transactions, scan, budget, pay
}

struct MainTabView: View {
    @ObservedObject var coordinator: AppCoordinator
    @State private var selectedTab: MainTab = .dashboard
    @State private var isSideMenuOpen = false
    @State private var menuDestination: SideMenuDestination?
    @State private var showAddTransaction = false
    @State private var showAssistant = false
    @State private var menuSummary = SideMenuSummary()

    // nil-checked by AppCoordinatorView before this view is shown
    private var user: User { coordinator.currentUser! }

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(
                viewModel: DashboardViewModel(
                    transactionRepository: coordinator.transactionRepository,
                    currentUser: user
                ),
                onAddTransaction: { showAddTransaction = true },
                onViewAllTransactions: { selectedTab = .transactions }
            )
            .tabItem { Label("Home", systemImage: "house.fill") }
            .tag(MainTab.dashboard)

            TransactionsView(
                viewModel: TransactionsViewModel(
                    repository: coordinator.transactionRepository,
                    userId: user.id
                ),
                onAdd: { showAddTransaction = true }
            )
            .tabItem { Label("History", systemImage: "list.bullet") }
            .tag(MainTab.transactions)

            ScannerView(onRecord: recordUPIPayment)
                // The raised button below draws over this item; keep the label for VoiceOver
                .tabItem {
                    Label {
                        Text("Scan")
                    } icon: {
                        Image(uiImage: ScanButtonMetrics.blankTabIcon)
                    }
                }
                .tag(MainTab.scan)

            BudgetView(
                viewModel: BudgetViewModel(
                    budgetRepository: coordinator.budgetRepository,
                    transactionRepository: coordinator.transactionRepository,
                    userId: user.id
                )
            )
            .tabItem { Label("Budget", systemImage: "chart.pie.fill") }
            .tag(MainTab.budget)

            PaymentView(onScan: { selectedTab = .scan }, onRecord: recordUPIPayment)
                .tabItem { Label("Pay", systemImage: "indianrupeesign.circle") }
                .tag(MainTab.pay)
        }
        .environment(\.openSideMenu, {
            withAnimation(.snappy) { isSideMenuOpen = true }
            Task { await loadMenuSummary() }
        })
        .overlay(alignment: .bottomTrailing) {
            if selectedTab != .scan && !isSideMenuOpen {
                assistantButton.ignoresSafeArea(.keyboard)
            }
        }
        .overlay(alignment: .bottom) {
            if !isSideMenuOpen { scanButton.ignoresSafeArea(.keyboard) }
        }
        .overlay(alignment: .leading) { sideMenu }
        .sheet(isPresented: $showAddTransaction) {
            AddTransactionView(
                viewModel: AddTransactionViewModel(
                    addTransactionUseCase: AddTransactionUseCase(
                        repository: coordinator.transactionRepository
                    ),
                    userId: user.id
                ),
                onSaved: { _ in showAddTransaction = false }
            )
            .themedSheet()
        }
        .sheet(isPresented: $showAssistant) {
            assistant
                .themedSheet()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $menuDestination) { destination in
            menuScreen(for: destination)
                .environment(\.openSideMenu, nil)
                .themedSheet()
        }
    }

    private var assistant: some View {
        AssistantView(
            viewModel: AssistantViewModel(
                repository: coordinator.transactionRepository,
                userId: user.id
            )
        )
        .environment(\.openSideMenu, nil)
    }

    private var assistantButton: some View {
        Button {
            showAssistant = true
        } label: {
            Image(systemName: "sparkles")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(Color("HeroCard").gradient, in: Circle())
                .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
        }
        .accessibilityLabel("Ask SpendWise assistant")
        .padding(.trailing, 20)
        .padding(.bottom, 96) // clears the tab bar
    }

    // Larger centre button that rises above the tab bar
    private var scanButton: some View {
        Button {
            selectedTab = .scan
        } label: {
            Image(systemName: "qrcode.viewfinder")
                .font(.title.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 66, height: 66)
                .background(Color("HeroCard").gradient, in: Circle())
                .overlay(Circle().strokeBorder(Color("ThemeBackground"), lineWidth: 4))
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
        }
        .accessibilityLabel("Scan and pay")
        .padding(.bottom, ScanButtonMetrics.bottomOffset)
    }

    @ViewBuilder
    private var sideMenu: some View {
        if isSideMenuOpen {
            ZStack(alignment: .leading) {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .onTapGesture { closeSideMenu() }
                    .accessibilityLabel("Close menu")
                    .accessibilityAddTraits(.isButton)
                SideMenuView(
                    userName: user.displayName ?? "SpendWise user",
                    userEmail: user.email,
                    summary: menuSummary,
                    onSelect: { destination in
                        closeSideMenu()
                        if destination == .addTransaction {
                            showAddTransaction = true
                        } else {
                            menuDestination = destination
                        }
                    },
                    onSignOut: {
                        closeSideMenu()
                        coordinator.handleSignOut()
                    },
                    onClose: closeSideMenu
                )
                .transition(.move(edge: .leading))
            }
            .transition(.opacity)
        }
    }

    // Saves a UPI payment the user confirmed after returning from their UPI app
    private func recordUPIPayment(_ request: UPIPaymentRequest, status: Transaction.TransactionStatus) async {
        let useCase = AddTransactionUseCase(repository: coordinator.transactionRepository)
        do {
            _ = try await useCase.execute(
                userId: user.id,
                categoryId: nil,
                title: request.payeeName,
                amount: request.amount,
                type: .debit,
                paymentMethod: .upi,
                note: request.transactionNote,
                transactionDate: .now,
                status: status
            )
        } catch {
            Logger(subsystem: "com.spendwise", category: "Payment").error("Saving UPI payment failed: \(error.localizedDescription)")
        }
    }

    private func loadMenuSummary() async {
        let parts = Calendar.current.dateComponents([.month, .year], from: .now)
        guard let month = parts.month, let year = parts.year else { return }
        let spent = (try? await coordinator.transactionRepository.totalSpend(userId: user.id, month: month, year: year)) ?? 0
        let budgets = (try? await coordinator.budgetRepository.fetchCurrent(userId: user.id, month: month, year: year)) ?? []
        let total = budgets.reduce(0) { $0 + $1.amount }
        menuSummary = SideMenuSummary(spent: spent, budget: total > 0 ? total : nil)
    }

    private func closeSideMenu() {
        withAnimation(.snappy) { isSideMenuOpen = false }
    }

    @ViewBuilder
    private func menuScreen(for destination: SideMenuDestination) -> some View {
        switch destination {
        case .analytics:
            AnalyticsView(
                viewModel: AnalyticsViewModel(
                    transactionRepository: coordinator.transactionRepository,
                    budgetRepository: coordinator.budgetRepository,
                    userId: user.id
                )
            )
        case .settings:
            SettingsView(
                viewModel: SettingsViewModel(
                    currentUser: coordinator.currentUser,
                    onSignOut: { coordinator.handleSignOut() }
                )
            )
        case .assistant:
            assistant
        case .addTransaction:
            EmptyView()
        }
    }
}
