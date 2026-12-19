import SwiftUI

struct PaymentStatusView: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String?

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 56))
                .foregroundStyle(iconColor)
                .accessibilityHidden(true)

            Text(title)
                .font(.title3)
                .fontWeight(.semibold)

            if let subtitle {
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .cardStyle()
        .accessibilityLabel("\(title). \(subtitle ?? "")")
    }
}
