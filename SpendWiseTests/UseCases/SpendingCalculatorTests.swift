import XCTest
@testable import SpendWise

final class SpendingCalculatorTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Kolkata") ?? .current
        return calendar
    }()

    // 15 March 2026, 12:00 IST
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: 15, hour: 12)) ?? Date()
    }

    private func transaction(
        _ title: String,
        _ amount: Double,
        type: SpendWise.Transaction.TransactionType = .debit,
        category: String? = "food",
        method: SpendWise.Transaction.PaymentMethod = .upi,
        status: SpendWise.Transaction.TransactionStatus = .completed,
        month: Int = 3,
        day: Int = 10
    ) -> SpendWise.Transaction {
        let date = calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 10)) ?? now
        let iso = ISO8601DateFormatter().string(from: date)
        return SpendWise.Transaction(
            id: UUID().uuidString, userId: "user-1", categoryId: category, title: title,
            amount: amount, type: type, paymentMethod: method, upiTransactionId: nil, upiRefId: nil,
            status: status, note: nil, transactionDate: iso, createdAt: iso, updatedAt: iso,
            clientId: UUID().uuidString
        )
    }

    private func calculator(_ transactions: [SpendWise.Transaction]) -> SpendingCalculator {
        SpendingCalculator(transactions: transactions, now: now, calendar: calendar)
    }

    func testSummaryCountsOnlyThisMonthsExpenses() {
        let sut = calculator([
            transaction("Swiggy", 450),
            transaction("Zomato", 550),
            transaction("Salary", 50_000, type: .credit, category: "income"),
            transaction("Old rent", 15_000, category: "rent", month: 2)
        ])
        let summary = sut.summary(SpendingFilter(period: .thisMonth))
        XCTAssertEqual(summary.total, 1_000)
        XCTAssertEqual(summary.count, 2)
        XCTAssertEqual(summary.average, 500)
        XCTAssertEqual(summary.largest, 550)
    }

    func testFailedTransactionsAreIgnored() {
        let sut = calculator([transaction("Swiggy", 450), transaction("Declined", 999, status: .failed)])
        XCTAssertEqual(sut.summary(SpendingFilter(period: .thisMonth)).total, 450)
    }

    func testNetIsIncomeMinusExpenses() {
        let sut = calculator([
            transaction("Salary", 50_000, type: .credit, category: "income"),
            transaction("Rent", 15_000, category: "rent")
        ])
        XCTAssertEqual(sut.summary(SpendingFilter(period: .thisMonth, direction: .both)).total, 35_000)
    }

    func testCategoryAndSearchFilters() {
        let sut = calculator([
            transaction("Swiggy dinner", 450),
            transaction("Uber", 300, category: "transport", method: .card)
        ])
        XCTAssertEqual(sut.summary(SpendingFilter(period: .thisMonth, category: "FOOD")).total, 450)
        XCTAssertEqual(sut.summary(SpendingFilter(period: .thisMonth, paymentMethod: "card")).total, 300)
        XCTAssertEqual(sut.summary(SpendingFilter(period: .thisMonth, searchText: "swiggy")).total, 450)
    }

    func testBreakdownSharesAddUpAndAreSorted() {
        let sut = calculator([
            transaction("Swiggy", 750),
            transaction("Uber", 250, category: "transport")
        ])
        let shares = sut.breakdownByCategory(SpendingFilter(period: .thisMonth))
        XCTAssertEqual(shares.map(\.category), ["food", "transport"])
        XCTAssertEqual(shares[0].share, 0.75, accuracy: 0.0001)
        XCTAssertEqual(shares.map(\.share).reduce(0, +), 1, accuracy: 0.0001)
    }

    func testCompareThisMonthWithLastMonth() {
        let sut = calculator([
            transaction("Swiggy", 800),
            transaction("Swiggy", 1_000, month: 2)
        ])
        let comparison = sut.compare(SpendingFilter(period: .thisMonth), with: .lastMonth)
        XCTAssertEqual(comparison.current, 800)
        XCTAssertEqual(comparison.previous, 1_000)
        XCTAssertEqual(comparison.difference, -200)
        XCTAssertEqual(comparison.percentChange ?? 0, -0.2, accuracy: 0.0001)
    }

    func testTopMerchantsGroupsByTitle() {
        let sut = calculator([
            transaction("Swiggy", 400),
            transaction("Swiggy", 600),
            transaction("Uber", 300, category: "transport")
        ])
        let top = sut.topMerchants(SpendingFilter(period: .thisMonth), limit: 1)
        XCTAssertEqual(top, [MerchantTotal(title: "Swiggy", total: 1_000, count: 2)])
    }

    func testEmptyDataGivesZeroes() {
        let summary = calculator([]).summary(SpendingFilter(period: .lastWeek))
        XCTAssertEqual(summary, SpendingSummary(total: 0, count: 0, average: 0, largest: 0))
    }
}
