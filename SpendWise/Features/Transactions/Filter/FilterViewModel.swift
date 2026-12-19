import Combine
import Foundation

@MainActor
final class FilterViewModel: ObservableObject {
    @Published var selectedType: Transaction.TransactionType?
    @Published var selectedCategoryId: String?
    @Published var startDate: Date = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    @Published var endDate: Date = Date()
    @Published var isDateFilterActive: Bool = false

    var onApply: ((FilterViewModel) -> Void)?

    func reset() {
        selectedType = nil
        selectedCategoryId = nil
        startDate = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        endDate = Date()
        isDateFilterActive = false
    }

    func apply() {
        onApply?(self)
    }
}
