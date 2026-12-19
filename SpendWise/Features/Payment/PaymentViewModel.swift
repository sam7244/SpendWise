import Combine
import Foundation
import OSLog

enum PaymentState {
    case idle
    case selectingApp
    case awaitingCallback
    case verifying
    case polling(attempt: Int)
    case success(txnId: String)
    case failed(reason: String)
    case timeout
}

@MainActor
final class PaymentViewModel: ObservableObject {
    @Published var state: PaymentState = .idle
    @Published var amount: String = ""
    @Published var note: String = ""
    @Published var selectedApp: UPIApp?

    private var upiPaymentId: String?
    private var transactionId: String?
    private var callbackTimeoutTask: Task<Void, Never>?
    private var pollingTask: Task<Void, Never>?

    private let initiateUseCase: InitiateUPIPaymentUseCase
    private let verifyUseCase: VerifyUPIPaymentUseCase

    init(initiateUseCase: InitiateUPIPaymentUseCase, verifyUseCase: VerifyUPIPaymentUseCase) {
        self.initiateUseCase = initiateUseCase
        self.verifyUseCase = verifyUseCase
        listenForCallback()
    }

    func initiatePayment(via app: UPIApp) async {
        guard let amt = Double(amount), amt > 0 else { return }
        selectedApp = app
        state = .awaitingCallback

        do {
            let order = try await initiateUseCase.execute(amount: amt, note: note.isEmpty ? nil : note)
            upiPaymentId = order.upiPaymentId
            transactionId = order.transactionId

            let request = UPIPaymentRequest(
                payeeUPI: order.merchantUpiId,
                payeeName: order.merchantName,
                amount: amt,
                transactionNote: note.isEmpty ? "SpendWise Payment" : note,
                transactionId: order.transactionId,
                callbackURL: "spendwise://upi-callback?id=\(order.upiPaymentId)"
            )

            guard await UPIDeepLinkHandler.open(request, via: app) else {
                state = .failed(reason: "\(app.displayName) could not be opened")
                return
            }

            startCallbackTimeout()

        } catch {
            state = .failed(reason: error.localizedDescription)
            Logger.payment.error("Payment initiation failed: \(error.localizedDescription)")
        }
    }

    private func listenForCallback() {
        NotificationCenter.default.addObserver(
            forName: .upiCallbackReceived,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor [weak self] in
                guard let params = notification.userInfo?["params"] as? UPICallbackParams else { return }
                await self?.handleCallback(params: params)
            }
        }
    }

    private func handleCallback(params: UPICallbackParams) async {
        callbackTimeoutTask?.cancel()
        pollingTask?.cancel()
        state = .verifying

        guard let upiPaymentId else {
            state = .failed(reason: "Reference lost")
            return
        }

        do {
            let result = try await verifyUseCase.execute(
                upiPaymentId: upiPaymentId,
                transactionId: transactionId,
                callbackParams: params
            )
            switch result.verifiedStatus {
            case "success":
                state = .success(txnId: result.upiTxnId ?? "")
                Logger.payment.info("Payment verified successfully: \(result.upiTxnId ?? "")")
            case "failed":
                state = .failed(reason: "Payment declined by bank")
            default:
                startPolling()
            }
            await SyncManager.shared.syncNow()
        } catch {
            state = .failed(reason: error.localizedDescription)
            Logger.payment.error("Callback verification failed: \(error.localizedDescription)")
        }
    }

    private func startCallbackTimeout() {
        callbackTimeoutTask = Task {
            try? await Task.sleep(nanoseconds: SyncConstants.callbackTimeoutNano)
            guard !Task.isCancelled else { return }
            Logger.payment.warning("Callback timeout — switching to polling")
            startPolling()
        }
    }

    private func startPolling() {
        var attempt = 0
        pollingTask = Task {
            while attempt < SyncConstants.maxPollAttempts, !Task.isCancelled {
                attempt += 1
                state = .polling(attempt: attempt)
                try? await Task.sleep(nanoseconds: SyncConstants.pollingIntervalNano)
                guard let upiPaymentId, !Task.isCancelled else { return }
                if let status = try? await verifyUseCase.pollStatus(upiPaymentId: upiPaymentId) {
                    if status == "success" { state = .success(txnId: ""); return }
                    if status == "failed"  { state = .failed(reason: "Payment failed"); return }
                }
            }
            if !Task.isCancelled { state = .timeout }
        }
    }

    func cancel() {
        callbackTimeoutTask?.cancel()
        pollingTask?.cancel()
        state = .idle
    }
}

enum SyncConstants {
    static let pollingIntervalNano: UInt64    = 10_000_000_000  // 10 seconds
    static let callbackTimeoutNano: UInt64    = 180_000_000_000 // 3 minutes
    static let maxPollAttempts: Int           = 5
}
