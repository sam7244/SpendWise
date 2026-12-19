import SwiftUI

struct BudgetProgressCard: View {
    let progress: BudgetProgress

    private var barColor: Color {
        if progress.isOverBudget { return .red }
        if progress.percentage > 0.8 { return .orange }
        return .accentColor
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label {
                    Text(progress.category?.name ?? "Budget")
                        .font(.subheadline)
                        .fontWeight(.medium)
                } icon: {
                    Image(systemName: progress.category?.icon ?? "chart.pie.fill")
                        .accessibilityHidden(true)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(progress.spent.inrFormatted)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(progress.isOverBudget ? .red : .primary)
                    Text("of \(progress.budget.amount.inrFormatted)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            ProgressView(value: progress.percentage)
                .tint(barColor)

            if progress.isOverBudget {
                Text("Over budget by \((progress.spent - progress.budget.amount).inrFormatted)")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(progress.category?.name ?? "Budget"): spent \(progress.spent.inrFormatted) of \(progress.budget.amount.inrFormatted). \(progress.isOverBudget ? "Over budget" : "\(Int(progress.percentage * 100)) percent used")")
    }
}
