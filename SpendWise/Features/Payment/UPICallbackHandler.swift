import Foundation

struct UPICallbackParams {
    let status: String?
    let txnId: String?
    let txnRef: String?
    let responseCode: String?

    init(from queryItems: [URLQueryItem]) {
        var dict: [String: String] = [:]
        for item in queryItems { dict[item.name.lowercased()] = item.value }
        status       = dict["status"]
        txnId        = dict["txnid"] ?? dict["txn_id"]
        txnRef       = dict["txnref"] ?? dict["txn_ref"]
        responseCode = dict["responsecode"] ?? dict["response_code"]
    }

    var inferredStatus: String {
        let uppercased = status?.uppercased() ?? ""
        if uppercased == "SUCCESS" || responseCode == "00" { return "success" }
        if uppercased == "FAILURE" || uppercased == "FAILED" { return "failed" }
        return "pending"
    }
}

enum UPIPaymentError: LocalizedError {
    case appNotInstalled(UPIApp)
    case callbackTimeout
    case verificationFailed(reason: String)
    case networkUnavailable

    var errorDescription: String? {
        switch self {
        case .appNotInstalled(let app):
            return "\(app.displayName) is not installed on this device"
        case .callbackTimeout:
            return "Payment confirmation timed out. Check your UPI app."
        case .verificationFailed(let reason):
            return reason
        case .networkUnavailable:
            return "No internet connection. Payment will sync when online."
        }
    }
}

final class UPICallbackHandler {
    static func handle(url: URL) -> (upiPaymentId: String?, params: UPICallbackParams)? {
        guard url.scheme == "spendwise", url.host == "upi-callback" else { return nil }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let params = UPICallbackParams(from: items)
        let id = items.first { $0.name == "id" }?.value
        return (id, params)
    }
}
