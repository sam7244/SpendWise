import SwiftUI

struct FilterView: View {
    @StateObject private var viewModel: FilterViewModel

    init(viewModel: @autoclosure @escaping () -> FilterViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Transaction Type") {
                    Picker("Type", selection: $viewModel.selectedType) {
                        Text("All").tag(Optional<SpendWise.Transaction.TransactionType>.none)
                        Text("Expenses").tag(Optional(SpendWise.Transaction.TransactionType.debit))
                        Text("Income").tag(Optional(SpendWise.Transaction.TransactionType.credit))
                    }
                    .pickerStyle(.segmented)
                }

                Section("Date Range") {
                    Toggle("Filter by Date", isOn: $viewModel.isDateFilterActive)
                    if viewModel.isDateFilterActive {
                        DatePicker("From", selection: $viewModel.startDate, displayedComponents: .date)
                        DatePicker("To", selection: $viewModel.endDate, displayedComponents: .date)
                    }
                }

                Section {
                    Button("Reset Filters", role: .destructive) {
                        viewModel.reset()
                    }
                }
            }
            .themedListBackground()
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        viewModel.apply()
                        dismiss()
                    }
                }
            }
        }
    }
}
