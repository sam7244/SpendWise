import SwiftUI

enum CardMetrics {
    static let cornerRadius: CGFloat = 20
    static let heroCornerRadius: CGFloat = 24
    static let padding: CGFloat = 16
    static let screenPadding: CGFloat = 16
    static let stackSpacing: CGFloat = 14
}

// Standard surface for grouped content — white in light mode, elevated gray in dark mode
struct CardModifier: ViewModifier {
    var padding: CGFloat = CardMetrics.padding

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color("ThemeCard"),
                in: RoundedRectangle(cornerRadius: CardMetrics.cornerRadius, style: .continuous)
            )
    }
}

// Accent-filled hero surface — used once per screen for the headline figure
struct HeroCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .background(
                Color("HeroCard").gradient,
                in: RoundedRectangle(cornerRadius: CardMetrics.heroCornerRadius, style: .continuous)
            )
    }
}

extension View {
    func cardStyle(padding: CGFloat = CardMetrics.padding) -> some View {
        modifier(CardModifier(padding: padding))
    }

    func heroCardStyle() -> some View {
        modifier(HeroCardModifier())
    }
}

// Lists and forms draw their own grouped background; swap it for the theme's
struct ThemedListBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(Color("ThemeBackground"))
    }
}

extension View {
    func themedListBackground() -> some View {
        modifier(ThemedListBackground())
    }
}
