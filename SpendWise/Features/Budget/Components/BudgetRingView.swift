import SwiftUI

struct BudgetRingView: View {
    let progress: BudgetProgress

    var body: some View {
        SpendingRingView(
            spent: progress.spent,
            budget: progress.budget.amount
        )
    }
}
