import SwiftUI

struct PaymentView: View {
    @StateObject private var viewModel = PaymentViewModel(
        initiateUseCase: InitiateUPIPaymentUseCase(),
        verifyUseCase: VerifyUPIPaymentUseCase()
    )
    @State private var showAppPicker = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    paymentAmountSection
                    payButton
                    paymentStatusSection
                }
                .padding(16)
            }
            .navigationTitle("UPI Payment")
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

    private var paymentAmountSection: some View {
        VStack(spacing: 16) {
            InputField(
                title: "Amount (₹)",
                placeholder: "0.00",
                text: $viewModel.amount,
                keyboardType: .decimalPad
            )
            InputField(
                title: "Note (optional)",
                placeholder: "What's this for?",
                text: $viewModel.note
            )
        }
        .cardStyle()
    }

    @ViewBuilder
    private var payButton: some View {
        switch viewModel.state {
        case .idle, .selectingApp:
            PrimaryButton(title: "Pay via UPI") {
                showAppPicker = true
            }
        case .awaitingCallback:
            PrimaryButton(title: "Waiting for UPI App...", isLoading: true) {}
        case .verifying:
            PrimaryButton(title: "Verifying Payment...", isLoading: true) {}
        case .polling(let attempt):
            PrimaryButton(title: "Checking Status (\(attempt)/5)...", isLoading: true) {}
        case .success, .failed, .timeout:
            SecondaryButton(title: "New Payment") {
                viewModel.cancel()
            }
        }
    }

    @ViewBuilder
    private var paymentStatusSection: some View {
        switch viewModel.state {
        case .success(let txnId):
            PaymentStatusView(
                icon: "checkmark.circle.fill",
                iconColor: .green,
                title: "Payment Successful",
                subtitle: txnId.isEmpty ? nil : "Transaction ID: \(txnId)"
            )
        case .failed(let reason):
            PaymentStatusView(
                icon: "xmark.circle.fill",
                iconColor: .red,
                title: "Payment Failed",
                subtitle: reason
            )
        case .timeout:
            PaymentStatusView(
                icon: "clock.badge.exclamationmark",
                iconColor: .orange,
                title: "Status Unknown",
                subtitle: "Your bank may settle this within 24 hours. Check your UPI app."
            )
        default:
            EmptyView()
        }
    }
}
