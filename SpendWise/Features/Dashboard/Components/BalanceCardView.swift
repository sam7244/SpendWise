import SwiftUI

struct BalanceCardView: View {
    let balance: Double
    let monthlySpend: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Total balance")
                .font(.subheadline)
                .opacity(0.9)

            Text(balance.inrFormatted)
                .font(.largeTitle.weight(.bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            HStack {
                Label("Spent this month", systemImage: "arrow.up.circle.fill")
                    .font(.subheadline)
                Spacer()
                Text(monthlySpend.inrFormatted)
                    .font(.subheadline.weight(.semibold).monospacedDigit())
            }
            .padding(.top, 10)
        }
        .heroCardStyle()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Total balance \(balance.inrFormatted). Spent this month \(monthlySpend.inrFormatted)")
    }
}
