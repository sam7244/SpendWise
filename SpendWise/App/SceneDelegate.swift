import UIKit
import Supabase
import OSLog

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url else { return }

        // Handle Supabase email confirmation callback — spendwise://auth-callback#access_token=...
        if url.host == "auth-callback" {
            Task {
                do {
                    try await SupabaseManager.shared.client.auth.session(from: url)
                    NotificationCenter.default.post(name: .authCallbackReceived, object: nil)
                } catch {
                    Logger.auth.error("Auth callback failed: \(error.localizedDescription)")
                }
            }
            return
        }

        // Handle UPI callback URL — spendwise://upi-callback?id=...
        guard let result = UPICallbackHandler.handle(url: url) else { return }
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
