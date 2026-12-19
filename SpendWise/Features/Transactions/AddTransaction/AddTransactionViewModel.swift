import Combine
import Foundation
import OSLog

@MainActor
final class AddTransactionViewModel: ObservableObject {
    @Published var title: String = ""
    @Published var amount: String = ""
    @Published var note: String = ""
    @Published var type: Transaction.TransactionType = .debit
    @Published var paymentMethod: Transaction.PaymentMethod = .cash
    @Published var selectedCategoryId: String?
    @Published var transactionDate: Date = Date()
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let addTransactionUseCase: AddTransactionUseCase
    private let userId: String

    init(addTransactionUseCase: AddTransactionUseCase, userId: String) {
        self.addTransactionUseCase = addTransactionUseCase
        self.userId = userId
    }

    func submit() async -> Transaction? {
        guard !title.isEmpty else {
            errorMessage = "Please enter a title"
            return nil
        }
        guard let amountValue = Double(amount), amountValue > 0 else {
            errorMessage = "Please enter a valid amount"
            return nil
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let transaction = try await addTransactionUseCase.execute(
                userId: userId,
                categoryId: selectedCategoryId,
                title: title,
                amount: amountValue,
                type: type,
                paymentMethod: paymentMethod,
                note: note.isEmpty ? nil : note,
                transactionDate: transactionDate
            )
            Logger.sync.info("Transaction added: \(transaction.id)")
            return transaction
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Add transaction failed: \(error.localizedDescription)")
            return nil
        }
    }
}
