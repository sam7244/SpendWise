import SwiftUI

struct AddTransactionView: View {
    @StateObject private var viewModel: AddTransactionViewModel
    @Environment(\.dismiss) private var dismiss
    let onSaved: (SpendWise.Transaction) -> Void

    init(
        viewModel: @autoclosure @escaping () -> AddTransactionViewModel,
        onSaved: @escaping (SpendWise.Transaction) -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel())
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Title", text: $viewModel.title)
                    TextField("Amount", text: $viewModel.amount)
                        .keyboardType(.decimalPad)
                    TextField("Note (optional)", text: $viewModel.note)
                }

                Section("Type") {
                    Picker("Type", selection: $viewModel.type) {
                        Text("Expense").tag(SpendWise.Transaction.TransactionType.debit)
                        Text("Income").tag(SpendWise.Transaction.TransactionType.credit)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Payment Method") {
                    Picker("Method", selection: $viewModel.paymentMethod) {
                        ForEach(SpendWise.Transaction.PaymentMethod.allCases, id: \.self) { method in
                            Text(method.rawValue.capitalized).tag(method)
                        }
                    }
                }

                Section("Date") {
                    DatePicker(
                        "Date",
                        selection: $viewModel.transactionDate,
                        displayedComponents: .date
                    )
                }

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .themedListBackground()
            .navigationTitle("Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            if let transaction = await viewModel.submit() {
                                onSaved(transaction)
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
        }
    }
}
