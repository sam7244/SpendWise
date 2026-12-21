import SwiftUI

struct PaymentStatusView: View {
    let icon: String
    let iconColor: Color
    let title: String
    var amount: String?
    let subtitle: String?
    var onDone: (() -> Void)?

    @ScaledMetric(relativeTo: .largeTitle) private var iconSize: CGFloat = 64

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: iconSize))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(iconColor)
                .accessibilityHidden(true)

            Text(title)
                .font(.title2.weight(.bold))

            if let amount, let value = Double(amount) {
                Text(value.inrFormatted)
                    .font(.title.weight(.semibold).monospacedDigit())
            }

            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if let onDone {
                SecondaryButton(title: "New payment", action: onDone)
                    .padding(.top, 8)
            }
        }
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: CardMetrics.heroCornerRadius, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(title). \(subtitle ?? "")")
    }
}
