import SwiftUI

struct RecentTransactionsView: View {
    let transactions: [SpendWise.Transaction]
    let onViewAll: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            CardHeader(title: "Recent", actionTitle: "See all", action: onViewAll)
                .padding(.bottom, 6)

            if transactions.isEmpty {
                EmptyStateView(
                    systemImage: "list.bullet.rectangle",
                    title: "No Transactions",
                    message: "Tap + to add your first transaction"
                )
            } else {
                ForEach(transactions) { transaction in
                    TransactionRowView(transaction: transaction)
                        .padding(.vertical, 8)
                    if transaction.id != transactions.last?.id {
                        Divider().padding(.leading, 52)
                    }
                }
            }
        }
        .cardStyle()
    }
}
