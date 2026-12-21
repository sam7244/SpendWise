import SwiftUI

// Pay anyone: type their UPI ID or scan their QR, then pick a UPI app.
// The payment goes straight to the entered account through the chosen app.
struct PaymentView: View {
    var onScan: () -> Void = {}
    var onRecord: (UPIPaymentRequest, Transaction.TransactionStatus) async -> Void = { _, _ in }

    @State private var upiID = ""
    @State private var payeeName = ""
    @State private var amount = ""
    @State private var note = ""
    @State private var errorMessage: String?
    @State private var paymentStart: UPIPaymentStart?
    @FocusState private var focusedField: Field?

    private enum Field { case upiID, name, amount, note }

    private let quickAmounts: [Double] = [500, 1000, 2000]

    private var payee: UPIQRCode? {
        let trimmed = upiID.trimmingCharacters(in: .whitespaces).lowercased()
        guard let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return UPIQRCode(string: "upi://pay?pa=\(encoded)")
    }

    private var amountValue: Double? {
        Double(amount).flatMap { $0 > 0 ? $0 : nil }
    }

    private var canPay: Bool { payee != nil && amountValue != nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: CardMetrics.stackSpacing) {
                    payeeCard
                    amountCard
                    noteCard
                    if let errorMessage {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                    appsCard
                }
                .padding(.horizontal, CardMetrics.screenPadding)
                .padding(.bottom, 120)
            }
            .background(Color("ThemeBackground"))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Pay")
            .mainScreenChrome()
            .upiPaymentFlow(start: $paymentStart) { request, status in
                await onRecord(request, status)
                resetForm()
            }
        }
    }

    // MARK: - Payee

    private var payeeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pay to").font(.subheadline).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                Image(systemName: "at")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                TextField("UPI ID, e.g. name@okaxis", text: $upiID)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)
                    .focused($focusedField, equals: .upiID)
                    .accessibilityLabel("Payee UPI ID")
                if payee != nil {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .accessibilityLabel("Valid UPI ID")
                }
            }
            .padding(12)
            .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            TextField("Name (optional)", text: $payeeName)
                .focused($focusedField, equals: .name)
                .padding(12)
                .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            if !upiID.isEmpty && payee == nil {
                Text("Enter a UPI ID like name@bank").font(.caption).foregroundStyle(.orange)
            }

            Button(action: onScan) {
                Label("Scan QR instead", systemImage: "qrcode.viewfinder")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
        .cardStyle()
    }

    // MARK: - Amount

    private var amountCard: some View {
        VStack(spacing: 10) {
            Text("Amount").font(.footnote).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("₹").font(.title.weight(.semibold)).foregroundStyle(.secondary)
                TextField("0", text: $amount)
                    .font(.largeTitle.weight(.bold).monospacedDigit())
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .fixedSize()
                    .focused($focusedField, equals: .amount)
                    .accessibilityLabel("Amount in rupees")
            }
            HStack(spacing: 8) {
                ForEach(quickAmounts, id: \.self) { value in
                    FilterChip(
                        title: value.inrFormattedNoDecimal,
                        isSelected: Double(amount) == value,
                        unselectedBackground: Color(.systemGray6)
                    ) {
                        amount = String(Int(value))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .background(Color("ThemeCard"), in: RoundedRectangle(cornerRadius: CardMetrics.heroCornerRadius, style: .continuous))
    }

    private var noteCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "text.alignleft").foregroundStyle(.secondary).accessibilityHidden(true)
            TextField("What's this for?", text: $note)
                .focused($focusedField, equals: .note)
                .accessibilityLabel("Note")
        }
        .cardStyle()
    }

    // MARK: - Apps

    private var appsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(payTitle).font(.headline)
            UPIAppIconRow { app in Task { await pay(with: app) } }
                .disabled(!canPay)
                .opacity(canPay ? 1 : 0.4)
        }
        .cardStyle()
    }

    private var payTitle: String {
        guard let payee, let amountValue else { return "Enter UPI ID and amount to pay" }
        return "Pay \(amountValue.inrFormatted) to \(payeeName.isEmpty ? payee.payeeUPI : payeeName)"
    }

    private func pay(with app: UPIApp) async {
        guard let payee, let amountValue else { return }
        focusedField = nil
        errorMessage = nil
        let request = UPIPaymentRequest(
            payeeUPI: payee.payeeUPI,
            payeeName: payeeName.isEmpty ? payee.payeeUPI : payeeName,
            amount: amountValue,
            transactionNote: note.isEmpty ? "SpendWise payment" : note,
            transactionId: "",
            callbackURL: ""
        )
        // A typed UPI ID is treated as a person: copy it and open the app
        paymentStart = UPIPaymentStart(request: request, app: app, isMerchant: false)
    }

    private func resetForm() {
        upiID = ""
        payeeName = ""
        amount = ""
        note = ""
    }
}
