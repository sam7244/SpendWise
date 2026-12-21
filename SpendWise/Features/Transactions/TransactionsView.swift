import SwiftUI

struct TransactionRowView: View {
    let transaction: SpendWise.Transaction

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: transaction.type == .credit ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                .font(.title3)
                .foregroundStyle(transaction.type == .credit ? Color.green : Color.red)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(.body)
                if let note = transaction.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text((transaction.type == .credit ? "+" : "-") + transaction.amount.inrFormatted)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(transaction.type == .credit ? Color.green : Color.red)
                if let date = Date.from(isoString: transaction.transactionDate) {
                    Text(date.shortDateDisplay)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(transaction.title), \(transaction.type == .credit ? "received" : "spent") \(transaction.amount.inrFormatted)")
    }
}

struct TransactionsView: View {
    @StateObject private var viewModel: TransactionsViewModel
    let onAdd: () -> Void

    init(viewModel: @autoclosure @escaping () -> TransactionsViewModel, onAdd: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel())
        self.onAdd = onAdd
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.filteredTransactions) { transaction in
                    TransactionRowView(transaction: transaction)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        let transaction = viewModel.filteredTransactions[index]
                        Task { await viewModel.deleteTransaction(transaction) }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Transactions")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $viewModel.searchText, prompt: "Search transactions")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add", systemImage: "plus", action: onAdd)
                        .accessibilityLabel("Add transaction")
                }
                ToolbarItem(placement: .secondaryAction) {
                    Menu {
                        Button("All") { viewModel.selectedType = nil }
                        Button("Income") { viewModel.selectedType = .credit }
                        Button("Expenses") { viewModel.selectedType = .debit }
                    } label: {
                        Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                    }
                    .accessibilityLabel("Filter transactions")
                }
            }
            .overlay {
                if viewModel.isLoading {
                    LoadingView()
                }
                if viewModel.filteredTransactions.isEmpty && !viewModel.isLoading {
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
                }
            }
            .task { await viewModel.observeTransactions() }
            .refreshable { await viewModel.refresh() }
        }
    }
}
