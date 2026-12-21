import Foundation
import OSLog

struct UPIVerificationResult {
    let verifiedStatus: String
    let upiTxnId: String?
    let upiRefId: String?
}

final class VerifyUPIPaymentUseCase {

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    // Sends the UPI app's callback to the verify-upi-payment Edge Function.
    // The server looks up the linked transaction itself — the client cannot pick it.
    func execute(
        upiPaymentId: String,
        transactionId: String?,
        callbackParams: UPICallbackParams
    ) async throws -> UPIVerificationResult {
        let params: [String: String?] = [
            "Status": callbackParams.status,
            "txnId": callbackParams.txnId,
            "txnRef": callbackParams.txnRef,
            "responseCode": callbackParams.responseCode
        ]
        let body: [String: Any] = [
            "upiPaymentId": upiPaymentId,
            "callbackParams": params.compactMapValues { $0 }
        ]

        let json: [String: Any]
        do {
            json = try await apiClient.callFunction("verify-upi-payment", body: body)
        } catch {
            throw UPIPaymentError.verificationFailed(reason: error.localizedDescription)
        }

        guard let verifiedStatus = json["verifiedStatus"] as? String else {
            throw UPIPaymentError.verificationFailed(reason: "Invalid verification response")
        }

        Logger.payment.info("UPI verified: status=\(verifiedStatus)")

        return UPIVerificationResult(
            verifiedStatus: verifiedStatus,
            upiTxnId: json["upiTxnId"] as? String,
            upiRefId: json["upiRefId"] as? String
        )
    }

    // Poll Supabase for the payment status — Postgres column is snake_case
    func pollStatus(upiPaymentId: String) async throws -> String? {
        let rows = try await apiClient.fetchRows(table: "upi_payments", query: [
            URLQueryItem(name: "select", value: "verified_status"),
            URLQueryItem(name: "id", value: "eq.\(upiPaymentId)")
        ])
        return rows.first?["verified_status"] as? String
    }
}
