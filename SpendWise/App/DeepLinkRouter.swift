import Foundation
import Supabase
import OSLog

// Handles every spendwise:// URL the app is opened with.
//
// SpendWise uses the SwiftUI App lifecycle, which owns the window scene — a
// UISceneDelegate named in Info.plist is never asked to open URLs. URLs arrive
// through `.onOpenURL` on the WindowGroup (SpendWiseApp) and are routed here.
//
//   spendwise://auth-callback#access_token=…   Supabase email confirmation
//   spendwise://upi-callback?id=…&Status=…    UPI app returning a payment result

enum DeepLinkRouter {

    static func handle(_ url: URL) async {
        guard url.scheme == "spendwise" else { return }

        switch url.host {
        case "auth-callback":
            await handleAuthCallback(url)
        case "upi-callback":
            handleUPICallback(url)
        default:
            Logger.network.warning("Unhandled deep link host: \(url.host ?? "nil")")
        }
    }

    private static func handleAuthCallback(_ url: URL) async {
        do {
            try await SupabaseManager.shared.client.auth.session(from: url)
            NotificationCenter.default.post(name: .authCallbackReceived, object: nil)
        } catch {
            Logger.auth.error("Auth callback failed: \(error.localizedDescription)")
        }
    }
    
    private static func handleUPICallback(_ url: URL) {
        guard let result = UPICallbackHandler.handle(url: url) else { return }
        Logger.payment.info("UPI callback received for payment \(result.upiPaymentId ?? "unknown")")
        NotificationCenter.default.post(
            name: .upiCallbackReceived,
            object: nil,
            userInfo: [
                "upiPaymentId": result.upiPaymentId as Any,
                "params": result.params
            ]
        )
    }
}

extension Notification.Name {
    static let upiCallbackReceived = Notification.Name("UPICallbackReceived")
    static let authCallbackReceived = Notification.Name("AuthCallbackReceived")
}
