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

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    // Creates the pending transaction + upi_payments row on the server (create-upi-order)
    func execute(amount: Double, note: String?, categoryId: String? = nil) async throws -> UPIOrderResult {
        var body: [String: Any] = [
            "amount": amount,
            "note": note ?? ""
        ]
        if let categoryId {
            body["categoryId"] = categoryId
        }

        let json: [String: Any]
        do {
            json = try await apiClient.callFunction("create-upi-order", body: body)
        } catch {
            throw UPIPaymentError.verificationFailed(reason: "Order creation failed: \(error.localizedDescription)")
        }

        guard let transactionId = json["transactionId"] as? String,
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
