import SwiftUI

// Shown over the app for a moment after launch. It starts exactly where the system
// launch screen (AppLogo on LaunchBackground) leaves off, so the hand-over is seamless.
struct SplashView: View {
    @State private var showsName = false

    var body: some View {
        ZStack {
            Color("LaunchBackground").ignoresSafeArea()
            VStack(spacing: 20) {
                Image("AppLogo")
                    .accessibilityHidden(true)
                VStack(spacing: 6) {
                    Text("SpendWise")
                        .font(.largeTitle.weight(.bold))
                    Text("Spend smart. Ask anything.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .opacity(showsName ? 1 : 0)
                .offset(y: showsName ? 0 : 8)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("SpendWise")
        .task {
            withAnimation(.easeOut(duration: SplashTiming.nameFadeIn)) { showsName = true }
        }
    }
}

enum SplashTiming {
    static let nameFadeIn: Double = 0.4
    static let visibleFor: Duration = .milliseconds(1_200)
    static let fadeOut: Double = 0.35
}

// Light / Dark / System appearance, chosen in Settings
enum AppTheme: String, CaseIterable, Identifiable {
    case system, light, dark

    static let storageKey = "appTheme"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// Sheets are presented in their own hierarchy, so they apply the chosen theme themselves
private struct ThemedSheet: ViewModifier {
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system

    func body(content: Content) -> some View {
        content.preferredColorScheme(theme.colorScheme)
    }
}

extension View {
    func themedSheet() -> some View {
        modifier(ThemedSheet())
    }
}
