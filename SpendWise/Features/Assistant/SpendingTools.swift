import Foundation
import FoundationModels

// Tools the on-device model calls. Each one runs exact maths in SpendingCalculator
// and returns a short plain-text result the model turns into an answer.

actor SpendingDataStore {
    private(set) var calculator = SpendingCalculator(transactions: [])

    func update(transactions: [Transaction]) {
        calculator = SpendingCalculator(transactions: transactions)
    }
}

nonisolated enum SpendingToolFormatting {
    static func money(_ value: Double) -> String {
        value.formatted(.currency(code: "INR"))
    }

    static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }

    static func filter(
        period: String,
        direction: String?,
        category: String?,
        paymentMethod: String?,
        search: String?
    ) -> SpendingFilter {
        SpendingFilter(
            period: SpendingPeriod(rawValue: period) ?? .thisMonth,
            direction: direction.flatMap(SpendingDirection.init(rawValue:)) ?? .spent,
            category: category,
            paymentMethod: paymentMethod,
            searchText: search
        )
    }

    static func describe(_ filter: SpendingFilter) -> String {
        var parts = [filter.period.displayName]
        if let category = filter.category, !category.isEmpty { parts.append("category \(category)") }
        if let method = filter.paymentMethod, !method.isEmpty { parts.append("via \(method)") }
        if let search = filter.searchText, !search.isEmpty { parts.append("matching \"\(search)\"") }
        return parts.joined(separator: ", ")
    }
}

private let periodGuide = "One of: today, yesterday, this_week, last_week, this_month, last_month, last_30_days, last_90_days, this_year, all_time"

// MARK: - Summary

nonisolated struct SpendingSummaryTool: Tool {
    let store: SpendingDataStore
    let name = "getSpendingSummary"
    let description = "Total, count, average and largest amount of the user's transactions for a period, optionally filtered."

    @Generable
    struct Arguments {
        @Guide(description: periodGuide)
        var period: String
        @Guide(description: "spent (expenses, default), received (income) or both (net = income − expenses)")
        var direction: String?
        @Guide(description: "Category name to filter by, e.g. food. Omit for all categories.")
        var category: String?
        @Guide(description: "Payment method: upi, cash, card, netbanking or manual. Omit for all.")
        var paymentMethod: String?
        @Guide(description: "Word to search in transaction titles and notes, e.g. a shop name.")
        var search: String?
    }

    func call(arguments: Arguments) async throws -> String {
        let filter = SpendingToolFormatting.filter(
            period: arguments.period, direction: arguments.direction,
            category: arguments.category, paymentMethod: arguments.paymentMethod,
            search: arguments.search
        )
        let summary = await store.calculator.summary(filter)
        let label = filter.direction == .both ? "Net" : (filter.direction == .received ? "Received" : "Spent")
        return """
        \(label) for \(SpendingToolFormatting.describe(filter)): \(SpendingToolFormatting.money(summary.total)) \
        across \(summary.count) transactions; average \(SpendingToolFormatting.money(summary.average)); \
        largest \(SpendingToolFormatting.money(summary.largest)).
        """
    }
}

// MARK: - Category breakdown

nonisolated struct CategoryBreakdownTool: Tool {
    let store: SpendingDataStore
    let name = "getCategoryBreakdown"
    let description = "How the user's spending in a period splits across categories, largest first, with each category's share."

    @Generable
    struct Arguments {
        @Guide(description: periodGuide)
        var period: String
        @Guide(description: "spent (default) or received")
        var direction: String?
    }

    func call(arguments: Arguments) async throws -> String {
        let filter = SpendingToolFormatting.filter(
            period: arguments.period, direction: arguments.direction,
            category: nil, paymentMethod: nil, search: nil
        )
        let shares = await store.calculator.breakdownByCategory(filter)
        guard !shares.isEmpty else { return "No transactions for \(filter.period.displayName)." }
        let lines = shares.map {
            "- \($0.category): \(SpendingToolFormatting.money($0.total)) (\(SpendingToolFormatting.percent($0.share)))"
        }
        return "By category for \(filter.period.displayName):\n" + lines.joined(separator: "\n")
    }
}

// MARK: - Period comparison

nonisolated struct ComparePeriodsTool: Tool {
    let store: SpendingDataStore
    let name = "comparePeriods"
    let description = "Compare the user's spending between two periods, e.g. this_month versus last_month."

    @Generable
    struct Arguments {
        @Guide(description: "The current period. " + periodGuide)
        var currentPeriod: String
        @Guide(description: "The period to compare against. " + periodGuide)
        var previousPeriod: String
        @Guide(description: "spent (default), received or both")
        var direction: String?
        @Guide(description: "Category name to filter by. Omit for all categories.")
        var category: String?
    }

    func call(arguments: Arguments) async throws -> String {
        let filter = SpendingToolFormatting.filter(
            period: arguments.currentPeriod, direction: arguments.direction,
            category: arguments.category, paymentMethod: nil, search: nil
        )
        let previous = SpendingPeriod(rawValue: arguments.previousPeriod) ?? .lastMonth
        let comparison = await store.calculator.compare(filter, with: previous)
        let change = comparison.percentChange.map { " (\(SpendingToolFormatting.percent($0)))" } ?? ""
        return """
        \(filter.period.displayName): \(SpendingToolFormatting.money(comparison.current)); \
        \(previous.displayName): \(SpendingToolFormatting.money(comparison.previous)); \
        difference: \(SpendingToolFormatting.money(comparison.difference))\(change).
        """
    }
}

// MARK: - Top merchants

nonisolated struct TopMerchantsTool: Tool {
    let store: SpendingDataStore
    let name = "getTopMerchants"
    let description = "The places or payees the user spent the most money on in a period."

    @Generable
    struct Arguments {
        @Guide(description: periodGuide)
        var period: String
        @Guide(description: "How many to return, 1 to 10", .range(1...10))
        var limit: Int
    }

    func call(arguments: Arguments) async throws -> String {
        let filter = SpendingToolFormatting.filter(
            period: arguments.period, direction: nil, category: nil, paymentMethod: nil, search: nil
        )
        let merchants = await store.calculator.topMerchants(filter, limit: arguments.limit)
        guard !merchants.isEmpty else { return "No spending for \(filter.period.displayName)." }
        let lines = merchants.map {
            "- \($0.title): \(SpendingToolFormatting.money($0.total)) over \($0.count) transactions"
        }
        return "Top payees for \(filter.period.displayName):\n" + lines.joined(separator: "\n")
    }
}

// MARK: - Transaction list

nonisolated struct ListTransactionsTool: Tool {
    let store: SpendingDataStore
    let name = "listTransactions"
    let description = "List individual transactions matching a filter, newest first, at most 15."

    @Generable
    struct Arguments {
        @Guide(description: periodGuide)
        var period: String
        @Guide(description: "spent (default), received or both")
        var direction: String?
        @Guide(description: "Category name to filter by. Omit for all categories.")
        var category: String?
        @Guide(description: "Word to search in titles and notes.")
        var search: String?
    }

    func call(arguments: Arguments) async throws -> String {
        let filter = SpendingToolFormatting.filter(
            period: arguments.period, direction: arguments.direction,
            category: arguments.category, paymentMethod: nil, search: arguments.search
        )
        let matches = await store.calculator.matching(filter)
            .sorted { $0.transactionDate > $1.transactionDate }
        guard !matches.isEmpty else { return "No transactions for \(SpendingToolFormatting.describe(filter))." }
        let lines = matches.prefix(15).map { transaction in
            let date = SpendingCalculator.parseDate(transaction.transactionDate)?
                .formatted(date: .abbreviated, time: .omitted) ?? transaction.transactionDate
            let sign = transaction.type == .credit ? "+" : "−"
            return "- \(date) \(transaction.title): \(sign)\(SpendingToolFormatting.money(transaction.amount))"
        }
        let more = matches.count > 15 ? "\n(\(matches.count - 15) more not shown)" : ""
        return lines.joined(separator: "\n") + more
    }
}
