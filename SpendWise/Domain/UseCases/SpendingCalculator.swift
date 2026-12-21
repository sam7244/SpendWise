import Foundation

// Deterministic spending maths for the assistant.
// The language model only chooses which calculation to run — every number comes from here.

nonisolated enum SpendingPeriod: String, CaseIterable, Sendable {
    case today
    case yesterday
    case thisWeek = "this_week"
    case lastWeek = "last_week"
    case thisMonth = "this_month"
    case lastMonth = "last_month"
    case last30Days = "last_30_days"
    case last90Days = "last_90_days"
    case thisYear = "this_year"
    case allTime = "all_time"

    var displayName: String {
        switch self {
        case .today: return "today"
        case .yesterday: return "yesterday"
        case .thisWeek: return "this week"
        case .lastWeek: return "last week"
        case .thisMonth: return "this month"
        case .lastMonth: return "last month"
        case .last30Days: return "the last 30 days"
        case .last90Days: return "the last 90 days"
        case .thisYear: return "this year"
        case .allTime: return "all time"
        }
    }

    // Half-open interval [start, end) in the given calendar
    func interval(now: Date, calendar: Calendar) -> DateInterval {
        let startOfToday = calendar.startOfDay(for: now)
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? now
        func interval(of component: Calendar.Component, offset: Int) -> DateInterval {
            let anchor = calendar.date(byAdding: component, value: offset, to: now) ?? now
            return calendar.dateInterval(of: component, for: anchor) ?? DateInterval(start: startOfToday, end: endOfToday)
        }
        switch self {
        case .today:
            return DateInterval(start: startOfToday, end: endOfToday)
        case .yesterday:
            let start = calendar.date(byAdding: .day, value: -1, to: startOfToday) ?? startOfToday
            return DateInterval(start: start, end: startOfToday)
        case .thisWeek: return interval(of: .weekOfYear, offset: 0)
        case .lastWeek: return interval(of: .weekOfYear, offset: -1)
        case .thisMonth: return interval(of: .month, offset: 0)
        case .lastMonth: return interval(of: .month, offset: -1)
        case .thisYear: return interval(of: .year, offset: 0)
        case .last30Days:
            let start = calendar.date(byAdding: .day, value: -29, to: startOfToday) ?? startOfToday
            return DateInterval(start: start, end: endOfToday)
        case .last90Days:
            let start = calendar.date(byAdding: .day, value: -89, to: startOfToday) ?? startOfToday
            return DateInterval(start: start, end: endOfToday)
        case .allTime:
            return DateInterval(start: .distantPast, end: .distantFuture)
        }
    }
}

nonisolated enum SpendingDirection: String, CaseIterable, Sendable {
    case spent
    case received
    case both
}

nonisolated struct SpendingFilter: Sendable {
    var period: SpendingPeriod
    var direction: SpendingDirection = .spent
    var category: String?
    var paymentMethod: String?
    var searchText: String?
}

nonisolated struct SpendingSummary: Equatable, Sendable {
    let total: Double
    let count: Int
    let average: Double
    let largest: Double
}

nonisolated struct CategoryShare: Equatable, Sendable {
    let category: String
    let total: Double
    let share: Double     // 0...1 of the period total
}

nonisolated struct MerchantTotal: Equatable, Sendable {
    let title: String
    let total: Double
    let count: Int
}

nonisolated struct PeriodComparison: Equatable, Sendable {
    let current: Double
    let previous: Double
    var difference: Double { current - previous }
    var percentChange: Double? { previous == 0 ? nil : (current - previous) / previous }
}

nonisolated struct SpendingCalculator: Sendable {
    let transactions: [Transaction]
    let now: Date
    let calendar: Calendar

    init(transactions: [Transaction], now: Date = Date(), calendar: Calendar = .current) {
        self.transactions = transactions
        self.now = now
        self.calendar = calendar
    }

    // MARK: - Filtering

    func matching(_ filter: SpendingFilter) -> [Transaction] {
        let range = filter.period.interval(now: now, calendar: calendar)
        return transactions.filter { transaction in
            guard transaction.status != .failed else { return false }
            switch filter.direction {
            case .spent where transaction.type != .debit: return false
            case .received where transaction.type != .credit: return false
            default: break
            }
            guard let date = Self.parseDate(transaction.transactionDate),
                  date >= range.start, date < range.end else { return false }
            if let category = filter.category?.trimmedNonEmpty,
               !(transaction.categoryId ?? "").localizedCaseInsensitiveContains(category) {
                return false
            }
            if let method = filter.paymentMethod?.trimmedNonEmpty,
               transaction.paymentMethod?.rawValue.caseInsensitiveCompare(method) != .orderedSame {
                return false
            }
            if let search = filter.searchText?.trimmedNonEmpty {
                let haystack = "\(transaction.title) \(transaction.note ?? "")"
                if !haystack.localizedCaseInsensitiveContains(search) { return false }
            }
            return true
        }
    }

    // MARK: - Calculations

    func summary(_ filter: SpendingFilter) -> SpendingSummary {
        let amounts = matching(filter).map(signedAmount(for: filter.direction))
        let total = amounts.reduce(0, +)
        return SpendingSummary(
            total: total,
            count: amounts.count,
            average: amounts.isEmpty ? 0 : total / Double(amounts.count),
            largest: amounts.map(abs).max() ?? 0
        )
    }

    func breakdownByCategory(_ filter: SpendingFilter) -> [CategoryShare] {
        var totals: [String: Double] = [:]
        for transaction in matching(filter) {
            let key = transaction.categoryId?.trimmedNonEmpty ?? "uncategorised"
            totals[key, default: 0] += transaction.amount
        }
        let grandTotal = totals.values.reduce(0, +)
        return totals
            .map { CategoryShare(category: $0.key, total: $0.value, share: grandTotal == 0 ? 0 : $0.value / grandTotal) }
            .sorted { $0.total > $1.total }
    }

    func topMerchants(_ filter: SpendingFilter, limit: Int) -> [MerchantTotal] {
        var totals: [String: (Double, Int)] = [:]
        for transaction in matching(filter) {
            let current = totals[transaction.title, default: (0, 0)]
            totals[transaction.title] = (current.0 + transaction.amount, current.1 + 1)
        }
        return totals
            .map { MerchantTotal(title: $0.key, total: $0.value.0, count: $0.value.1) }
            .sorted { $0.total > $1.total }
            .prefix(max(limit, 1))
            .map { $0 }
    }

    func compare(_ current: SpendingFilter, with previousPeriod: SpendingPeriod) -> PeriodComparison {
        var previous = current
        previous.period = previousPeriod
        return PeriodComparison(current: summary(current).total, previous: summary(previous).total)
    }

    static func parseDate(_ string: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: string) { return date }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: string)
    }

    // Net = received − spent
    private func signedAmount(for direction: SpendingDirection) -> (Transaction) -> Double {
        { transaction in
            guard direction == .both else { return transaction.amount }
            return transaction.type == .credit ? transaction.amount : -transaction.amount
        }
    }
}

private extension String {
    nonisolated var trimmedNonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
