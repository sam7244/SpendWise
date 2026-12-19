import SwiftUI

struct BalanceCardView: View {
    let balance: Double
    let monthlySpend: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Total Balance")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(balance.inrFormatted)
                .font(.largeTitle)
                .fontWeight(.bold)

            Divider()

            HStack {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("This Month")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(monthlySpend.inrFormatted)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.red)
                    }
                } icon: {
                    Image(systemName: "arrow.up.circle.fill")
                        .foregroundStyle(.red)
                        .accessibilityHidden(true)
                }
                Spacer()
            }
        }
        .cardStyle()
        .accessibilityLabel("Balance: \(balance.inrFormatted). Monthly spend: \(monthlySpend.inrFormatted)")
    }
}
