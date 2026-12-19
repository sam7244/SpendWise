import Combine
import SwiftUI

@MainActor
final class AnalyticsCoordinator: ObservableObject {
    let transactionRepository: TransactionRepository
    let userId: String

    init(transactionRepository: TransactionRepository, userId: String) {
        self.transactionRepository = transactionRepository
        self.userId = userId
    }
}
