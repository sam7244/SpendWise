import Supabase
import Foundation
import OSLog

struct UPIVerificationResult {
    let verifiedStatus: String
    let upiTxnId: String?
    let upiRefId: String?
}

final class VerifyUPIPaymentUseCase {

    init() {}

    func execute(
        upiPaymentId: String,
        transactionId: String?,
        callbackParams: UPICallbackParams
    ) async throws -> UPIVerificationResult {
        guard let url = URL(string: "\(SupabaseConfig.url)/functions/v1/verify-upi-payment") else {
            throw UPIPaymentError.networkUnavailable
        }

        let session = try await SupabaseManager.shared.client.auth.session
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")

        let params: [String: Any?] = [
            "Status": callbackParams.status,
            "txnId": callbackParams.txnId,
            "txnRef": callbackParams.txnRef,
            "responseCode": callbackParams.responseCode
        ]
        let body: [String: Any] = [
            "upiPaymentId": upiPaymentId,
            "transactionId": transactionId as Any,
            "callbackParams": params.compactMapValues { $0 }
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw UPIPaymentError.verificationFailed(reason: "Verification request failed")
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let verifiedStatus = json["verifiedStatus"] as? String else {
            throw UPIPaymentError.verificationFailed(reason: "Invalid verification response")
        }

        Logger.payment.info("UPI verified: status=\(verifiedStatus)")

        return UPIVerificationResult(
            verifiedStatus: verifiedStatus,
            upiTxnId: json["upiTxnId"] as? String,
            upiRefId: json["upiRefId"] as? String
        )
    }

    // Poll Supabase directly for payment status
    func pollStatus(upiPaymentId: String) async throws -> String? {
        let result = try await SupabaseManager.shared.client
            .from("upi_payments")
            .select("verifiedStatus")
            .eq("id", value: upiPaymentId)
            .single()
            .execute()

        guard let json = try JSONSerialization.jsonObject(with: result.data) as? [String: Any] else {
            return nil
        }
        return json["verifiedStatus"] as? String
    }
}
