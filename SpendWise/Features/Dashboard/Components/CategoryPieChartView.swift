import SwiftUI
import Charts

struct CategorySpendData: Identifiable {
    let id = UUID()
    let categoryName: String
    let icon: String
    let color: String
    let amount: Double
}

struct CategoryPieChartView: View {
    let data: [CategorySpendData]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("By Category")
                .font(.headline)

            if data.isEmpty {
                Text("No spending data yet")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .frame(height: 180)
            } else {
                Chart(data) { item in
                    BarMark(
                        x: .value("Amount", item.amount),
                        y: .value("Category", item.categoryName)
                    )
                    .foregroundStyle(by: .value("Category", item.categoryName))
                    .accessibilityLabel("\(item.categoryName): \(item.amount.inrFormatted)")
                }
                .chartLegend(.hidden)
                .accessibilityLabel("Category spending chart")
                .frame(height: 220)
            }
        }
        .cardStyle()
    }
}
