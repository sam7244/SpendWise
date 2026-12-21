import Foundation

// A merchant or person's UPI QR code: upi://pay?pa=name@bank&pn=Name&am=100&tn=Note
nonisolated struct UPIQRCode: Equatable, Sendable {
    let payeeUPI: String
    let payeeName: String?
    let amount: Double?
    let note: String?
    let merchantCode: String?
    let reference: String?

    init?(string: String) {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: trimmed),
              components.scheme?.lowercased() == "upi",
              components.host?.lowercased() == "pay" else { return nil }

        var values: [String: String] = [:]
        for item in components.queryItems ?? [] {
            values[item.name.lowercased()] = item.value?.trimmingCharacters(in: .whitespaces)
        }
        // A UPI address is "handle@provider"
        guard let payee = values["pa"], payee.contains("@"), !payee.hasPrefix("@"), !payee.hasSuffix("@") else {
            return nil
        }
        payeeUPI = payee
        payeeName = values["pn"].flatMap { $0.isEmpty ? nil : $0 }
        amount = values["am"].flatMap(Double.init).flatMap { $0 > 0 ? $0 : nil }
        note = values["tn"].flatMap { $0.isEmpty ? nil : $0 }
        merchantCode = values["mc"]
        reference = values["tr"]
    }

    var displayName: String { payeeName ?? payeeUPI }
}
