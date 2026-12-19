import SwiftUI

struct SpendingRingView: View {
    let spent: Double
    let budget: Double

    private var progress: Double {
        guard budget > 0 else { return 0 }
        return min(spent / budget, 1.0)
    }

    private var ringColor: Color {
        progress > 0.9 ? .red : progress > 0.7 ? .orange : .accentColor
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemGray5), lineWidth: 12)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(ringColor, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: progress)

            VStack(spacing: 4) {
                Text("\(Int(progress * 100))%")
                    .font(.title3)
                    .fontWeight(.bold)
                Text("used")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 100, height: 100)
        .accessibilityLabel("Budget used: \(Int(progress * 100)) percent. Spent \(spent.inrFormatted) of \(budget.inrFormatted)")
    }
}
