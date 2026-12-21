import OSLog
import SwiftUI
import UIKit

// A payment the user asked to make, before any UPI app is opened
struct UPIPaymentStart: Identifiable, Equatable {
    let id = UUID()
    let request: UPIPaymentRequest
    let app: UPIApp
    // Merchant codes may be opened with a deep link. UPI apps block deep-linked payments to
    // personal accounts, so for those we copy the UPI ID and open the app for the user to paste.
    let isMerchant: Bool

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
}

enum UPIPaymentOutcome {
    case paid, notSure, failed

    var status: Transaction.TransactionStatus? {
        switch self {
        case .paid: return .completed
        case .notSure: return .pending
        case .failed: return nil
        }
    }
}

extension UPIApp {
    // Opens the app's home screen, with no payment filled in
    var homeURL: URL? {
        self == .generic ? nil : URL(string: "\(rawValue)://")
    }
}

// Runs a payment: deep link or copy-and-open, then asks "did it go through?" when the user returns
private struct UPIPaymentFlowModifier: ViewModifier {
    @Binding var start: UPIPaymentStart?
    let onRecord: (UPIPaymentRequest, Transaction.TransactionStatus) async -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var handoff: UPIPaymentStart?
    @State private var awaitingReturn: UPIPaymentStart?
    @State private var confirming: UPIPaymentStart?
    @State private var errorMessage: String?

    func body(content: Content) -> some View {
        content
            .onChange(of: start) { _, newValue in
                guard let newValue else { return }
                start = nil
                if newValue.isMerchant {
                    Task { await openDeepLink(newValue) }
                } else {
                    UIPasteboard.general.string = newValue.request.payeeUPI
                    handoff = newValue
                }
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active, let payment = awaitingReturn else { return }
                awaitingReturn = nil
                confirming = payment
            }
            .alert(
                "UPI ID copied",
                isPresented: Binding(get: { handoff != nil }, set: { if !$0 { handoff = nil } }),
                presenting: handoff
            ) { payment in
                if payment.app.homeURL != nil {
                    Button("Open \(payment.app.displayName)") { Task { await openHome(payment) } }
                }
                Button("Cancel", role: .cancel) { }
            } message: { payment in
                Text(handoffMessage(for: payment))
            }
            .confirmationDialog(
                confirmTitle,
                isPresented: Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } }),
                titleVisibility: .visible,
                presenting: confirming
            ) { payment in
                Button("Yes, it's paid") { record(payment, .paid) }
                Button("Not sure, save as pending") { record(payment, .notSure) }
                Button("No, it didn't go through", role: .destructive) { record(payment, .failed) }
            }
            .alert(
                "Couldn't open UPI app",
                isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
            ) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "")
            }
    }

    private var confirmTitle: String {
        guard let payment = confirming else { return "" }
        return "Did your \(payment.request.amount.inrFormatted) payment to \(payment.request.payeeName) go through?"
    }

    private func handoffMessage(for payment: UPIPaymentStart) -> String {
        let amount = payment.request.amount.inrFormatted
        return "\(payment.request.payeeUPI) is on your clipboard. In \(payment.app.displayName), tap "
            + "\"Pay UPI ID\" (or \"To UPI ID\"), paste it and pay \(amount). "
            + "UPI apps only allow payments to people when you start them inside the app."
    }

    private func openDeepLink(_ payment: UPIPaymentStart) async {
        if await UPIDeepLinkHandler.open(payment.request, via: payment.app) {
            awaitingReturn = payment
        } else {
            errorMessage = "No UPI app could be opened on this device."
        }
    }

    private func openHome(_ payment: UPIPaymentStart) async {
        guard let url = payment.app.homeURL, await UIApplication.shared.open(url) else {
            errorMessage = "\(payment.app.displayName) isn't installed."
            return
        }
        awaitingReturn = payment
    }

    private func record(_ payment: UPIPaymentStart, _ outcome: UPIPaymentOutcome) {
        confirming = nil
        guard let status = outcome.status else {
            Logger(subsystem: "com.spendwise", category: "Payment").info("Payment not completed; nothing saved")
            return
        }
        Task { await onRecord(payment.request, status) }
    }
}

extension View {
    func upiPaymentFlow(
        start: Binding<UPIPaymentStart?>,
        onRecord: @escaping (UPIPaymentRequest, Transaction.TransactionStatus) async -> Void
    ) -> some View {
        modifier(UPIPaymentFlowModifier(start: start, onRecord: onRecord))
    }
}
