import SwiftUI

struct TransactionRowView: View {
    let transaction: SpendWise.Transaction

    private var isCredit: Bool { transaction.type == .credit }

    private var methodSymbol: String {
        switch transaction.paymentMethod {
        case .upi: return "qrcode"
        case .card: return "creditcard.fill"
        case .cash: return "banknote.fill"
        case .netbanking: return "building.columns.fill"
        default: return isCredit ? "arrow.down" : "arrow.up"
        }
    }

    private var subtitle: String {
        var parts: [String] = []
        if let method = transaction.paymentMethod { parts.append(method == .upi ? "UPI" : method.rawValue.capitalized) }
        if let date = Date.from(isoString: transaction.transactionDate) { parts.append(date.shortDateDisplay) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(systemName: methodSymbol, tint: isCredit ? .green : .red)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(.body)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text((isCredit ? "+" : "−") + transaction.amount.inrFormatted)
                    .font(.body.weight(.semibold).monospacedDigit())
                    .foregroundStyle(isCredit ? Color.green : Color.primary)
                if transaction.status != .completed {
                    Text(transaction.status.rawValue.capitalized)
                        .font(.caption)
                        .foregroundStyle(transaction.status == .failed ? Color.red : Color.orange)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(transaction.title), \(isCredit ? "received" : "spent") \(transaction.amount.inrFormatted), \(transaction.status.rawValue)")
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
                Section {
                    filterChips
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                ForEach(dayGroups, id: \.title) { group in
                    Section {
                        ForEach(group.transactions) { transaction in
                            TransactionRowView(transaction: transaction)
                                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        Task { await viewModel.deleteTransaction(transaction) }
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    } header: {
                        HStack {
                            Text(group.title)
                            Spacer()
                            Text(group.net.inrFormattedNoDecimal).monospacedDigit()
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .themedListBackground()
            .navigationTitle("Transactions")
            .mainScreenChrome()
            .searchable(text: $viewModel.searchText, prompt: "Search transactions")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add", systemImage: "plus.circle.fill", action: onAdd)
                        .accessibilityLabel("Add transaction")
                }
            }
            .overlay {
                if viewModel.isLoading {
                    LoadingView()
                } else if viewModel.filteredTransactions.isEmpty {
                    EmptyStateView(
                        systemImage: "list.bullet.rectangle",
                        title: "No Transactions",
                        message: "Tap + to add your first transaction"
                    )
                }
            }
            .task { await viewModel.observeTransactions() }
            .refreshable { await viewModel.refresh() }
        }
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "All", isSelected: viewModel.selectedType == nil) { viewModel.selectedType = nil }
                FilterChip(title: "Expenses", isSelected: viewModel.selectedType == .debit) { viewModel.selectedType = .debit }
                FilterChip(title: "Income", isSelected: viewModel.selectedType == .credit) { viewModel.selectedType = .credit }
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Grouping by day (presentation only)

    private struct DayGroup {
        let title: String
        let transactions: [SpendWise.Transaction]
        var net: Double {
            transactions.reduce(0) { $0 + ($1.type == .credit ? $1.amount : -$1.amount) }
        }
    }

    private var dayGroups: [DayGroup] {
        let calendar = Calendar.current
        var order: [String] = []
        var buckets: [String: [SpendWise.Transaction]] = [:]
        for transaction in viewModel.filteredTransactions {
            let title = Self.dayTitle(for: Date.from(isoString: transaction.transactionDate), calendar: calendar)
            if buckets[title] == nil { order.append(title) }
            buckets[title, default: []].append(transaction)
        }
        return order.map { DayGroup(title: $0, transactions: buckets[$0] ?? []) }
    }

    private static func dayTitle(for date: Date?, calendar: Calendar) -> String {
        guard let date else { return "Earlier" }
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.day().month(.wide))
    }
}
