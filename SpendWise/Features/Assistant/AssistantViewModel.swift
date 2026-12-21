import Combine
import Foundation
import FoundationModels
import OSLog

struct AssistantMessage: Identifiable, Equatable {
    enum Role { case user, assistant }
    let id = UUID()
    let role: Role
    var text: String
}

enum AssistantAvailability: Equatable {
    case available
    case unavailable(String)
}

@MainActor
final class AssistantViewModel: ObservableObject {
    @Published private(set) var messages: [AssistantMessage] = []
    @Published private(set) var isResponding = false
    @Published var draft = ""
    @Published private(set) var availability: AssistantAvailability = .available

    let suggestions = [
        "How much did I spend this month?",
        "Where did my money go last month?",
        "Compare this month with last month",
        "What are my top 5 expenses this month?"
    ]

    private let repository: TransactionRepository
    private let userId: String
    private let store = SpendingDataStore()
    private var session: LanguageModelSession?
    private let logger = Logger(subsystem: "com.spendwise", category: "Assistant")

    init(repository: TransactionRepository, userId: String) {
        self.repository = repository
        self.userId = userId
        availability = Self.checkAvailability()
    }

    func send(_ text: String? = nil) async {
        let question = (text ?? draft).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isResponding, availability == .available else { return }
        draft = ""
        messages.append(AssistantMessage(role: .user, text: question))
        messages.append(AssistantMessage(role: .assistant, text: ""))
        let replyIndex = messages.count - 1
        isResponding = true
        defer { isResponding = false }

        do {
            // Refresh the data before each question so answers match the latest local writes
            await store.update(transactions: try await repository.fetchAll(userId: userId))
            let session = session ?? makeSession()
            self.session = session
            for try await partial in session.streamResponse(to: question) {
                messages[replyIndex].text = partial.content
            }
        } catch {
            logger.error("Assistant failed: \(error.localizedDescription)")
            messages[replyIndex].text = Self.message(for: error)
            // A failed session (e.g. context full) is replaced on the next question
            session = nil
        }
    }

    func clear() {
        messages.removeAll()
        session = nil
    }

    private func makeSession() -> LanguageModelSession {
        let today = Date().formatted(date: .complete, time: .omitted)
        let instructions = """
        You are SpendWise's assistant. You answer questions about the user's own spending.
        Today is \(today). Amounts are in Indian rupees (₹).
        Never calculate or estimate numbers yourself: always call a tool and use the numbers it returns.
        Use the period that matches the question; if none is given, use this_month.
        Answer in two or three short sentences. If a tool finds no data, say so plainly.
        Do not give investment or financial advice.
        """
        return LanguageModelSession(
            tools: [
                SpendingSummaryTool(store: store),
                CategoryBreakdownTool(store: store),
                ComparePeriodsTool(store: store),
                TopMerchantsTool(store: store),
                ListTransactionsTool(store: store)
            ],
            instructions: instructions
        )
    }

    private static func checkAvailability() -> AssistantAvailability {
        switch SystemLanguageModel.default.availability {
        case .available:
            return .available
        case .unavailable(.deviceNotEligible):
            return .unavailable("This iPhone doesn't support Apple Intelligence, which the assistant needs.")
        case .unavailable(.appleIntelligenceNotEnabled):
            return .unavailable("Turn on Apple Intelligence in Settings to use the assistant.")
        case .unavailable(.modelNotReady):
            return .unavailable("The on-device model is still downloading. Try again in a few minutes.")
        case .unavailable:
            return .unavailable("The assistant isn't available on this device right now.")
        }
    }

    private static func message(for error: Error) -> String {
        if let generationError = error as? LanguageModelSession.GenerationError {
            switch generationError {
            case .exceededContextWindowSize:
                return "This conversation got too long. Clear it and ask again."
            case .guardrailViolation, .refusal:
                return "I can't help with that. Try asking about your spending."
            default:
                break
            }
        }
        return "Something went wrong answering that. Please try again."
    }
}
