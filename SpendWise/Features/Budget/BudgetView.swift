import SwiftUI

struct BudgetView: View {
    @StateObject private var viewModel: BudgetViewModel
    @State private var isShowingAddBudget = false

    init(viewModel: @autoclosure @escaping () -> BudgetViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    private var totalBudget: Double { viewModel.budgetProgress.reduce(0) { $0 + $1.budget.amount } }
    private var totalSpent: Double { viewModel.budgetProgress.reduce(0) { $0 + $1.spent } }
    private var overCount: Int { viewModel.budgetProgress.filter(\.isOverBudget).count }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    LoadingView()
                } else if viewModel.budgetProgress.isEmpty {
                    VStack(spacing: 16) {
                        EmptyStateView(
                            systemImage: "chart.pie.fill",
                            title: "No Budgets",
                            message: "Set a monthly limit for a category, or for all your spending"
                        )
                        Button("Add Budget", systemImage: "plus") { isShowingAddBudget = true }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                    }
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            summaryCard

                            Text("By category")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .padding(.horizontal, 4)
                                .padding(.top, 6)

                            ForEach(viewModel.budgetProgress) { item in
                                BudgetProgressCard(progress: item)
                            }
                        }
                        .padding(.horizontal, CardMetrics.screenPadding)
                        .padding(.bottom, 24)
                    }
                }
            }
            .background(Color("ThemeBackground"))
            .navigationTitle("Budget")
            .mainScreenChrome()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Budget", systemImage: "plus") { isShowingAddBudget = true }
                }
            }
            .sheet(isPresented: $isShowingAddBudget) {
                AddBudgetView(viewModel: viewModel)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .task { await viewModel.loadBudgets() }
            .refreshable { await viewModel.loadBudgets() }
        }
    }

    private var summaryCard: some View {
        let ratio = totalBudget > 0 ? totalSpent / totalBudget : 0
        let remaining = totalBudget - totalSpent
        return HStack(spacing: 20) {
            RingProgressView(progress: ratio, tint: ratio > 1 ? .red : ratio > 0.85 ? .orange : .accentColor, lineWidth: 14) {
                VStack(spacing: 0) {
                    Text("\(Int(ratio * 100))%")
                        .font(.title2.weight(.bold).monospacedDigit())
                    Text("used")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 120, height: 120)

            VStack(alignment: .leading, spacing: 4) {
                Text(Date().formatted(.dateTime.month(.wide)))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(remaining >= 0 ? "\(remaining.inrFormattedNoDecimal) left" : "\((-remaining).inrFormattedNoDecimal) over")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(remaining >= 0 ? Color.primary : Color.red)
                Text("\(totalSpent.inrFormattedNoDecimal) of \(totalBudget.inrFormattedNoDecimal) spent")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if overCount > 0 {
                    Text(overCount == 1 ? "1 category over budget" : "\(overCount) categories over budget")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("ThemeCard"), in: RoundedRectangle(cornerRadius: CardMetrics.heroCornerRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
