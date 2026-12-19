import Supabase
import Foundation
import OSLog

struct UPIOrderResult {
    let transactionId: String
    let upiPaymentId: String
    let clientId: String
    let merchantUpiId: String
    let merchantName: String
}

final class InitiateUPIPaymentUseCase {

    init() {}

    func execute(amount: Double, note: String?) async throws -> UPIOrderResult {
        guard let url = URL(string: "\(SupabaseConfig.url)/functions/v1/create-upi-order") else {
            throw UPIPaymentError.networkUnavailable
        }

        let session = try await SupabaseManager.shared.client.auth.session
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "amount": amount,
            "note": note ?? ""
        ])

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw UPIPaymentError.verificationFailed(reason: "Order creation failed")
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let transactionId = json["transactionId"] as? String,
              let upiPaymentId = json["upiPaymentId"] as? String,
              let clientId = json["clientId"] as? String,
              let merchantUpiId = json["merchantUpiId"] as? String,
              let merchantName = json["merchantName"] as? String else {
            throw UPIPaymentError.verificationFailed(reason: "Invalid server response")
        }

        Logger.payment.info("UPI order created: transactionId=\(transactionId)")

        return UPIOrderResult(
            transactionId: transactionId,
            upiPaymentId: upiPaymentId,
            clientId: clientId,
            merchantUpiId: merchantUpiId,
            merchantName: merchantName
        )
    }
}
