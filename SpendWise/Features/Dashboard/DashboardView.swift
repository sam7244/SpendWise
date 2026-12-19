import SwiftUI

struct DashboardView: View {
    @State var viewModel: DashboardViewModel
    let onAddTransaction: () -> Void
    let onViewAllTransactions: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    SyncBannerView(
                        isSyncing: viewModel.isSyncing,
                        isOffline: viewModel.isOffline
                    )

                    BalanceCardView(
                        balance: viewModel.totalBalance,
                        monthlySpend: viewModel.monthlySpend
                    )
                    .padding(.horizontal, 16)

                    RecentTransactionsView(
                        transactions: viewModel.recentTransactions,
                        onViewAll: onViewAllTransactions
                    )
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 8)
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
            .task { await viewModel.loadData() }
            .refreshable { await viewModel.loadData() }
        }
    }
}
