import Foundation

final class AddTransactionUseCase {
    private let repository: TransactionRepository

    init(repository: TransactionRepository) {
        self.repository = repository
    }

    func execute(
        userId: String,
        categoryId: String?,
        title: String,
        amount: Double,
        type: Transaction.TransactionType,
        paymentMethod: Transaction.PaymentMethod?,
        note: String?,
        transactionDate: Date,
        status: Transaction.TransactionStatus = .completed
    ) async throws -> Transaction {
        let now = ISO8601DateFormatter().string(from: Date())
        let dateStr = ISO8601DateFormatter().string(from: transactionDate)

        let transaction = Transaction(
            id: UUID().uuidString,
            userId: userId,
            categoryId: categoryId,
            title: title,
            amount: amount,
            type: type,
            paymentMethod: paymentMethod,
            upiTransactionId: nil,
            upiRefId: nil,
            status: status,
            note: note,
            transactionDate: dateStr,
            createdAt: now,
            updatedAt: now,
            clientId: UUID().uuidString
        )

        try await repository.insert(transaction)
        return transaction
    }
}
