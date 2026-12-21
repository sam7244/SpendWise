import SwiftUI

struct AddBudgetView: View {
    @ObservedObject var viewModel: BudgetViewModel
    @Environment(\.dismiss) private var dismiss

    // nil = overall budget for all spending
    @State private var selectedCategoryId: String?
    @State private var amountText = ""
    @State private var period: Budget.BudgetPeriod = .monthly
    @State private var isSaving = false
    @State private var amountError: String?
    @FocusState private var isAmountFocused: Bool

    private let quickAmounts: [Double] = [2_000, 5_000, 10_000]

    private var categories: [Category] { viewModel.categoriesWithoutBudget() }

    private var amount: Double? {
        Double(amountText.replacingOccurrences(of: ",", with: ""))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("₹")
                            .font(.largeTitle.weight(.bold))
                            .foregroundStyle(.secondary)
                        TextField("0", text: $amountText)
                            .font(.largeTitle.weight(.bold).monospacedDigit())
                            .keyboardType(.decimalPad)
                            .focused($isAmountFocused)
                            .accessibilityLabel("Budget amount in rupees")
                            .onChange(of: amountText) { _, _ in amountError = nil }
                    }
                    HStack(spacing: 8) {
                        ForEach(quickAmounts, id: \.self) { value in
                            FilterChip(
                                title: value.inrFormattedNoDecimal,
                                isSelected: amount == value,
                                unselectedBackground: Color(.systemGray6)
                            ) {
                                amountText = String(Int(value))
                            }
                        }
                    }
                    if let amountError {
                        Text(amountError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("Amount")
                }

                Section("Period") {
                    Picker("Period", selection: $period) {
                        Text("Monthly").tag(Budget.BudgetPeriod.monthly)
                        Text("Weekly").tag(Budget.BudgetPeriod.weekly)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    if !viewModel.hasOverallBudget {
                        categoryRow(id: nil, name: "Overall", icon: "chart.pie.fill", detail: "All spending")
                    }
                    ForEach(categories) { category in
                        categoryRow(id: category.id, name: category.name, icon: category.icon, detail: nil)
                    }
                } header: {
                    Text("Category")
                } footer: {
                    if categories.isEmpty && viewModel.hasOverallBudget {
                        Text("Every category already has a budget this month.")
                    }
                }
            }
            .themedListBackground()
            .navigationTitle("Add Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") { Task { await save() } }
                            .disabled(!canSave)
                    }
                }
            }
            .onAppear {
                isAmountFocused = true
                if viewModel.hasOverallBudget { selectedCategoryId = categories.first?.id }
            }
        }
    }

    private var canSave: Bool {
        guard !amountText.isEmpty else { return false }
        return selectedCategoryId != nil || !viewModel.hasOverallBudget
    }

    private func categoryRow(id: String?, name: String, icon: String, detail: String?) -> some View {
        Button {
            selectedCategoryId = id
        } label: {
            HStack(spacing: 12) {
                IconBadge(systemName: icon, tint: .accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).foregroundStyle(.primary)
                    if let detail {
                        Text(detail).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if selectedCategoryId == id {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityLabel(name)
        .accessibilityAddTraits(selectedCategoryId == id ? .isSelected : [])
    }

    private func save() async {
        guard let amount, amount > 0 else {
            amountError = "Enter an amount greater than zero."
            return
        }
        isSaving = true
        defer { isSaving = false }
        if await viewModel.addBudget(categoryId: selectedCategoryId, amount: amount, period: period) {
            dismiss()
        }
    }
}
