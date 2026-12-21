import SwiftUI

struct AnalyticsView: View {
    @StateObject private var viewModel: AnalyticsViewModel

    init(viewModel: @autoclosure @escaping () -> AnalyticsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: CardMetrics.stackSpacing) {
                    Picker("Period", selection: $viewModel.selectedPeriod) {
                        Text("3 Months").tag(3)
                        Text("6 Months").tag(6)
                        Text("12 Months").tag(12)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: viewModel.selectedPeriod) { _ in
                        Task { await viewModel.loadAnalytics() }
                    }

                    MonthlyBarChartView(data: viewModel.monthlyData)
    
                    CategoryPieChartView(data: viewModel.categoryData)
                    }
                .padding(.horizontal, CardMetrics.screenPadding)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Export", systemImage: "square.and.arrow.up") {
                        Task { await viewModel.exportPDF() }
                    }
                    .disabled(viewModel.isExporting)
                    .accessibilityLabel("Export PDF report")
                }
            }
            .task { await viewModel.loadAnalytics() }
            .overlay {
                if viewModel.isLoading { LoadingView() }
            }
        }
    }
}
