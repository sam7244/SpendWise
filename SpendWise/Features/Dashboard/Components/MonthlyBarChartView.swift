import SwiftUI
import Charts

struct MonthlyChartData: Identifiable {
    let id = UUID()
    let month: Date
    let amount: Double
    let type: SpendWise.Transaction.TransactionType
}

struct MonthlyBarChartView: View {
    let data: [MonthlyChartData]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardHeader(title: "Monthly spending")

            Chart(data) { item in
                BarMark(
                    x: .value("Month", item.month, unit: .month),
                    y: .value("Amount", item.amount)
                )
                .foregroundStyle(item.type == .debit ? Color("HeroCard").gradient : Color.green.gradient)
                .cornerRadius(6)
                .position(by: .value("Type", item.type == .debit ? "Spent" : "Received"))
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(amount.inrFormattedNoDecimal)
                                .font(.caption2)
                        }
                    }
                }
            }
            .accessibilityLabel("Monthly spending chart")
            .frame(height: 180)
        }
        .cardStyle()
    }
}
