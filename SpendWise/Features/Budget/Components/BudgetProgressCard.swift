import SwiftUI

struct BudgetProgressCard: View {
    let progress: BudgetProgress

    private var tint: Color {
        if progress.isOverBudget { return .red }
        if progress.percentage > 0.85 { return .orange }
        return .accentColor
    }

    private var name: String {
        if let category = progress.category { return category.name }
        return progress.budget.categoryId == nil ? "Overall" : "Budget"
    }

    private var remainingText: String {
        let remaining = progress.budget.amount - progress.spent
        return remaining < 0 ? "Over \((-remaining).inrFormattedNoDecimal)" : "\(remaining.inrFormattedNoDecimal) left"
    }

    var body: some View {
        HStack(spacing: 14) {
            RingProgressView(progress: progress.percentage, tint: tint, lineWidth: 7) {
                Text("\(Int((progress.spent / max(progress.budget.amount, 1)) * 100))%")
                    .font(.caption.weight(.semibold).monospacedDigit())
            }
            .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 2) {
                Label {
                    Text(name).font(.headline)
                } icon: {
                    Image(systemName: progress.category?.icon ?? "chart.pie.fill")
                        .foregroundStyle(tint)
                        .accessibilityHidden(true)
                }
                Text("\(progress.spent.inrFormattedNoDecimal) of \(progress.budget.amount.inrFormattedNoDecimal) \(progress.budget.period == .weekly ? "this week" : "this month")")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Text(remainingText)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(progress.isOverBudget ? Color.red : Color.secondary)
                .multilineTextAlignment(.trailing)
        }
        .cardStyle(padding: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name): spent \(progress.spent.inrFormatted) of \(progress.budget.amount.inrFormatted). \(remainingText)")
    }
}
