import UIKit

enum UPIApp: String, CaseIterable, Identifiable {
    case gpay = "gpay"
    case phonepe = "phonepe"
    case paytm = "paytmmp"
    case bhim = "bhim"
    case generic = "upi"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .gpay:    return "Google Pay"
        case .phonepe: return "PhonePe"
        case .paytm:   return "Paytm"
        case .bhim:    return "BHIM"
        case .generic: return "Any UPI App"
        }
    }

    var isInstalled: Bool {
        guard let url = URL(string: "\(rawValue)://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    static var installedApps: [UPIApp] {
        allCases.filter { $0 != .generic && $0.isInstalled }
    }
}

struct UPIPaymentRequest {
    let payeeUPI: String
    let payeeName: String
    let amount: Double
    let transactionNote: String
    let transactionId: String
    let callbackURL: String

    func buildURL(for app: UPIApp) -> URL? {
        var components = URLComponents()
        components.scheme = app == .generic ? "upi" : app.rawValue
        // Google Pay and BHIM expect <scheme>://upi/pay; the others take <scheme>://pay
        switch app {
        case .gpay, .bhim:
            components.host = "upi"
            components.path = "/pay"
        default:
            components.host = "pay"
        }
        var items = [
            URLQueryItem(name: "pa", value: payeeUPI),
            URLQueryItem(name: "pn", value: payeeName),
            URLQueryItem(name: "am", value: String(format: "%.2f", amount)),
            URLQueryItem(name: "cu", value: "INR"),
            URLQueryItem(name: "tn", value: transactionNote)
        ]
        // Merchant-only fields. Google Pay declines person-to-person payments that carry them,
        // so they are sent only when set.
        if !transactionId.isEmpty { items.append(URLQueryItem(name: "tr", value: transactionId)) }
        if !callbackURL.isEmpty { items.append(URLQueryItem(name: "url", value: callbackURL)) }
        components.queryItems = items
        return components.url
    }
}

@MainActor
final class UPIDeepLinkHandler {
    static func open(_ request: UPIPaymentRequest, via app: UPIApp) async -> Bool {
        guard let url = request.buildURL(for: app) else { return false }
        if UIApplication.shared.canOpenURL(url) {
            return await UIApplication.shared.open(url)
        }
        if let fallback = request.buildURL(for: .generic),
           UIApplication.shared.canOpenURL(fallback) {
            return await UIApplication.shared.open(fallback)
        }
        return false
    }
}
