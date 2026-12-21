import SwiftUI

// Round app tile for a UPI app. Uses brand-like system colours and a letter mark,
// since the real app logos are trademarks and aren't bundled with SpendWise.
struct UPIAppIcon: View {
    let app: UPIApp
    var size: CGFloat = 56

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(tint.gradient)
                if app == .generic {
                    Image(systemName: "indianrupeesign")
                        .font(.title2.weight(.bold))
                } else {
                    Text(mark).font(.title2.weight(.heavy))
                }
            }
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .shadow(color: tint.opacity(0.3), radius: 4, y: 2)
            Text(app.displayName)
                .font(.caption)
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pay with \(app.displayName)")
        .accessibilityAddTraits(.isButton)
    }

    private var mark: String {
        switch app {
        case .gpay: return "G"
        case .phonepe: return "पे"
        case .paytm: return "P"
        case .bhim: return "B"
        case .generic: return ""
        }
    }

    private var tint: Color {
        switch app {
        case .gpay: return .blue
        case .phonepe: return .purple
        case .paytm: return .cyan
        case .bhim: return .orange
        case .generic: return Color("HeroCard")
        }
    }
}

// Row of app icons; shows every known app so the user sees the choice even before install
struct UPIAppIconRow: View {
    let onSelect: (UPIApp) -> Void

    private var apps: [UPIApp] {
        let installed = UPIApp.installedApps
        return (installed.isEmpty ? [] : installed) + [.generic]
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 12)], spacing: 16) {
            ForEach(apps) { app in
                Button { onSelect(app) } label: { UPIAppIcon(app: app) }
                    .buttonStyle(.plain)
            }
        }
    }
}
