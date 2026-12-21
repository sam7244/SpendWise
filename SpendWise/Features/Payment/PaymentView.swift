import SwiftUI

struct PaymentView: View {
    @StateObject private var viewModel = PaymentViewModel(
        initiateUseCase: InitiateUPIPaymentUseCase(),
        verifyUseCase: VerifyUPIPaymentUseCase()
    )
    @State private var showAppPicker = false
    @FocusState private var isAmountFocused: Bool

    private let quickAmounts: [Double] = [500, 1000, 2000]
    private let maxPollAttempts = 5

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: CardMetrics.stackSpacing) {
                    amountCard
                    noteCard
                    progressSection
                    actionButton
                    paymentStatusSection
                }
                .padding(.horizontal, CardMetrics.screenPadding)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Pay")
            .navigationBarTitleDisplayMode(.large)
        }
        .sheet(isPresented: $showAppPicker) {
            UPIAppPickerView { app in
                showAppPicker = false
                Task { await viewModel.initiatePayment(via: app) }
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }

    private var isEditable: Bool {
        switch viewModel.state {
        case .idle, .selectingApp: return true
        default: return false
        }
    }

    // MARK: - Amount

    private var amountCard: some View {
        VStack(spacing: 10) {
            Text("Amount")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("₹")
                    .font(.title.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("0", text: $viewModel.amount)
                    .font(.largeTitle.weight(.bold).monospacedDigit())
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .fixedSize()
                    .focused($isAmountFocused)
                    .accessibilityLabel("Amount in rupees")
            }

            HStack(spacing: 8) {
                ForEach(quickAmounts, id: \.self) { value in
                    FilterChip(
                        title: value.inrFormattedNoDecimal,
                        isSelected: Double(viewModel.amount) == value,
                        unselectedBackground: Color(.systemGray6)
                    ) {
                        viewModel.amount = String(Int(value))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: CardMetrics.heroCornerRadius, style: .continuous))
        .disabled(!isEditable)
    }

    private var noteCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "text.alignleft")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("What's this for?", text: $viewModel.note)
                .accessibilityLabel("Note")
        }
        .cardStyle()
        .disabled(!isEditable)
    }

    // MARK: - In-flight progress

    @ViewBuilder
    private var progressSection: some View {
        switch viewModel.state {
        case .awaitingCallback:
            progressCard(title: "Waiting for UPI app", detail: "Finish the payment in \(viewModel.selectedApp?.displayName ?? "your UPI app")", step: 1)
        case .verifying:
            progressCard(title: "Verifying payment", detail: "Confirming with the bank", step: 2)
        case .polling(let attempt):
            progressCard(
                title: "Checking status · \(attempt) of \(maxPollAttempts)",
                detail: "No callback yet. Checking again every 10 seconds.",
                step: 2,
                pollAttempt: attempt
            )
        default:
            EmptyView()
        }
    }

    private func progressCard(title: String, detail: String, step: Int, pollAttempt: Int? = nil) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ProgressView()
                .controlSize(.regular)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let pollAttempt {
                    HStack(spacing: 4) {
                        ForEach(1...maxPollAttempts, id: \.self) { index in
                            Capsule()
                                .fill(index <= pollAttempt ? Color.accentColor : Color(.systemGray5))
                                .frame(height: 5)
                        }
                    }
                    .accessibilityHidden(true)
                }
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Actions

    @ViewBuilder
    private var actionButton: some View {
        switch viewModel.state {
        case .idle, .selectingApp:
            PrimaryButton(title: payTitle) {
                isAmountFocused = false
                showAppPicker = true
            }
            .disabled((Double(viewModel.amount) ?? 0) <= 0)
        case .awaitingCallback, .verifying, .polling:
            Button("Cancel", role: .destructive) { viewModel.cancel() }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .buttonStyle(.bordered)
                .buttonBorderShape(.roundedRectangle(radius: 16))
                .controlSize(.large)
        case .success, .failed, .timeout:
            EmptyView()
        }
    }

    private var payTitle: String {
        guard let value = Double(viewModel.amount), value > 0 else { return "Pay via UPI" }
        return "Pay \(value.inrFormatted) via UPI"
    }

    // MARK: - Result

    @ViewBuilder
    private var paymentStatusSection: some View {
        switch viewModel.state {
        case .success(let txnId):
            PaymentStatusView(
                icon: "checkmark.circle.fill",
                iconColor: .green,
                title: "Payment successful",
                amount: viewModel.amount,
                subtitle: txnId.isEmpty ? nil : "UPI ref \(txnId)",
                onDone: viewModel.cancel
            )
        case .failed(let reason):
            PaymentStatusView(
                icon: "xmark.circle.fill",
                iconColor: .red,
                title: "Payment failed",
                amount: viewModel.amount,
                subtitle: reason,
                onDone: viewModel.cancel
            )
        case .timeout:
            PaymentStatusView(
                icon: "clock.badge.exclamationmark",
                iconColor: .orange,
                title: "Status unknown",
                amount: viewModel.amount,
                subtitle: "Your bank may settle this within 24 hours. Check your UPI app.",
                onDone: viewModel.cancel
            )
        default:
            EmptyView()
        }
    }
}
