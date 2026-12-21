import SwiftUI

struct BudgetView: View {
    @StateObject private var viewModel: BudgetViewModel

    init(viewModel: @autoclosure @escaping () -> BudgetViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    LoadingView()
                } else if viewModel.budgetProgress.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "chart.pie.fill")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                            .accessibilityHidden(true)
                        Text("No Budgets")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("Set budgets to track your spending")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(32)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.budgetProgress) { item in
                                BudgetProgressCard(progress: item)
                                    .padding(.horizontal, 16)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .background(Color(.systemGroupedBackground))
                }
            }
            .navigationTitle("Budget")
            .navigationBarTitleDisplayMode(.large)
            .task { await viewModel.loadBudgets() }
            .refreshable { await viewModel.loadBudgets() }
        }
    }
}
