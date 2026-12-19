import SwiftUI

struct RecentTransactionsView: View {
    let transactions: [SpendWise.Transaction]
    let onViewAll: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent")
                    .font(.headline)
                Spacer()
                Button("View All", action: onViewAll)
                    .font(.subheadline)
            }

            if transactions.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                        .accessibilityHidden(true)
                    Text("No Transactions")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("Tap + to add your first transaction")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 120)
            } else {
                ForEach(transactions) { transaction in
                    TransactionRowView(transaction: transaction)
                    if transaction.id != transactions.last?.id {
                        Divider()
                    }
                }
            }
        }
        .cardStyle()
    }
}
