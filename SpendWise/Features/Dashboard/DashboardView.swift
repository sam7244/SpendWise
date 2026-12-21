import SwiftUI

struct DashboardView: View {
    // @StateObject: the view owns one view model for its lifetime and re-renders on @Published changes
    @StateObject private var viewModel: DashboardViewModel
    let onAddTransaction: () -> Void
    let onViewAllTransactions: () -> Void

    init(
        viewModel: @autoclosure @escaping () -> DashboardViewModel,
        onAddTransaction: @escaping () -> Void,
        onViewAllTransactions: @escaping () -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel())
        self.onAddTransaction = onAddTransaction
        self.onViewAllTransactions = onViewAllTransactions
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: CardMetrics.stackSpacing) {
                    SyncBannerView(
                        isSyncing: viewModel.isSyncing,
                        isOffline: viewModel.isOffline
                    )

                    BalanceCardView(
                        balance: viewModel.totalBalance,
                        monthlySpend: viewModel.monthlySpend
                    )

                    HStack(spacing: 12) {
                        StatTile(title: "Income", value: monthTotal(.credit).inrFormattedNoDecimal, valueColor: .green)
                        StatTile(title: "Expenses", value: monthTotal(.debit).inrFormattedNoDecimal, valueColor: .red)
                    }

                    if !monthlyChartData.isEmpty {
                        MonthlyBarChartView(data: monthlyChartData)
                    }

                    RecentTransactionsView(
                        transactions: viewModel.recentTransactions,
                        onViewAll: onViewAllTransactions
                    )
                }
                .padding(.horizontal, CardMetrics.screenPadding)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add", systemImage: "plus.circle.fill", action: onAddTransaction)
                        .accessibilityLabel("Add transaction")
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button("Sync", systemImage: "arrow.clockwise") {
                        Task { await viewModel.refreshSync() }
                    }
                    .accessibilityLabel("Sync now")
                }
            }
            .task { await viewModel.observeTransactions() }
            .refreshable { await viewModel.refreshSync() }
        }
    }

    // MARK: - Presentation helpers (derived from already-loaded transactions)

    private func monthTotal(_ type: SpendWise.Transaction.TransactionType) -> Double {
        let calendar = Calendar.current
        return viewModel.transactions
            .filter { $0.type == type }
            .filter { transaction in
                guard let date = Date.from(isoString: transaction.transactionDate) else { return false }
                return calendar.isDate(date, equalTo: Date(), toGranularity: .month)
            }
            .reduce(0) { $0 + $1.amount }
    }

    private var monthlyChartData: [MonthlyChartData] {
        let calendar = Calendar.current
        let monthsShown = 6
        guard let start = calendar.date(byAdding: .month, value: -(monthsShown - 1), to: Date()),
              let firstMonth = calendar.dateInterval(of: .month, for: start)?.start else { return [] }

        var totals: [Date: Double] = [:]
        for transaction in viewModel.transactions where transaction.type == .debit {
            guard let date = Date.from(isoString: transaction.transactionDate), date >= firstMonth,
                  let month = calendar.dateInterval(of: .month, for: date)?.start else { continue }
            totals[month, default: 0] += transaction.amount
        }
        guard !totals.isEmpty else { return [] }
        return totals
            .sorted { $0.key < $1.key }
            .map { MonthlyChartData(month: $0.key, amount: $0.value, type: .debit) }
    }
}
