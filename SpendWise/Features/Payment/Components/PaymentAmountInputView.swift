import SwiftUI

struct PaymentAmountInputView: View {
    @Binding var amount: String
    @Binding var note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("₹")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                Text(amount.isEmpty ? "0.00" : amount)
                    .font(.largeTitle)
                    .fontWeight(.bold)
            }

            TextField("What's this for?", text: $note)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .accessibilityLabel("Amount: \(amount.isEmpty ? "0" : amount) rupees. Note: \(note)")
    }
}
