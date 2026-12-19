import Combine
import SwiftUI

@MainActor
final class PaymentCoordinator: ObservableObject {
    @Published var isPresented: Bool = false

    func show() { isPresented = true }
    func dismiss() { isPresented = false }
}
