import Combine
import SwiftUI

// Root coordinator — manages auth state and main tab navigation
@MainActor
final class AppCoordinator: ObservableObject {
    @Published var currentUser: User?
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
        if coordinator.currentUser == nil {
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

struct MainTabView: View {
    @ObservedObject var coordinator: AppCoordinator
    @State private var showAddTransaction = false

    var body: some View {
        TabView {
            DashboardView(
                viewModel: DashboardViewModel(
                    transactionRepository: coordinator.transactionRepository,
                    currentUser: coordinator.currentUser! // nil-checked by coordinator logic
                ),
                onAddTransaction: { showAddTransaction = true },
                onViewAllTransactions: {}
            )
            .tabItem {
                Label("Dashboard", systemImage: "house.fill")
            }

            TransactionsView(
                viewModel: TransactionsViewModel(
                    repository: coordinator.transactionRepository,
                    userId: coordinator.currentUser!.id
                ),
                onAdd: { showAddTransaction = true }
            )
            .tabItem {
                Label("Transactions", systemImage: "list.bullet")
            }

            BudgetView(
                viewModel: BudgetViewModel(
                    budgetRepository: coordinator.budgetRepository,
                    transactionRepository: coordinator.transactionRepository,
                    userId: coordinator.currentUser!.id
                )
            )
            .tabItem {
                Label("Budget", systemImage: "chart.pie.fill")
            }

            PaymentView()
                .tabItem {
                    Label("Payment", systemImage: "indianrupeesign.circle")
                }

            AnalyticsView(
                viewModel: AnalyticsViewModel(
                    transactionRepository: coordinator.transactionRepository,
                    userId: coordinator.currentUser!.id
                )
            )
            .tabItem {
                Label("Analytics", systemImage: "chart.bar.fill")
            }

            SettingsView(
                viewModel: SettingsViewModel(
                    currentUser: coordinator.currentUser,
                    onSignOut: { coordinator.handleSignOut() }
                )
            )
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
        .sheet(isPresented: $showAddTransaction) {
            AddTransactionView(
                viewModel: AddTransactionViewModel(
                    addTransactionUseCase: AddTransactionUseCase(
                        repository: coordinator.transactionRepository
                    ),
                    userId: coordinator.currentUser!.id
                ),
                onSaved: { _ in showAddTransaction = false }
            )
        }
    }
}
