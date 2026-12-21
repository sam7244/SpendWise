import SwiftUI

// Places that are not in the tab bar, reached from the side menu
enum SideMenuDestination: String, Identifiable, CaseIterable {
    case analytics, assistant, addTransaction, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .analytics: return "Analytics"
        case .assistant: return "Ask SpendWise"
        case .addTransaction: return "Add Transaction"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .analytics: return "chart.bar.fill"
        case .assistant: return "sparkles"
        case .addTransaction: return "plus.circle.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

private struct OpenSideMenuKey: EnvironmentKey {
    static let defaultValue: (() -> Void)? = nil
}

extension EnvironmentValues {
    var openSideMenu: (() -> Void)? {
        get { self[OpenSideMenuKey.self] }
        set { self[OpenSideMenuKey.self] = newValue }
    }
}

// Small inline title plus the menu button, for every main screen
private struct MainScreenChrome: ViewModifier {
    @Environment(\.openSideMenu) private var openSideMenu

    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let openSideMenu {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Menu", systemImage: "line.3.horizontal", action: openSideMenu)
                    }
                }
            }
    }
}

extension View {
    func mainScreenChrome() -> some View {
        modifier(MainScreenChrome())
    }
}

// What the side menu shows about this month
struct SideMenuSummary: Equatable {
    var spent: Double = 0
    var budget: Double?

    var progress: Double? {
        guard let budget, budget > 0 else { return nil }
        return min(spent / budget, 1)
    }
}

struct SideMenuView: View {
    let userName: String
    let userEmail: String
    let summary: SideMenuSummary
    let onSelect: (SideMenuDestination) -> Void
    let onSignOut: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            profileHeader
            summaryCard
            VStack(spacing: 0) {
                ForEach(SideMenuDestination.allCases) { destination in
                    Button {
                        onSelect(destination)
                    } label: {
                        HStack(spacing: 14) {
                            IconBadge(systemName: destination.systemImage, tint: .accentColor, size: 34)
                            Text(destination.title).font(.body)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer()
            Button(role: .destructive, action: onSignOut) {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.body.weight(.medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.red)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .frame(maxWidth: 300, maxHeight: .infinity, alignment: .topLeading)
        .background(Color("ThemeCard"))
    }

    private var profileHeader: some View {
        HStack(spacing: 12) {
            Text(String(userName.prefix(1)).uppercased())
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(Color("HeroCard").gradient, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(userName).font(.headline).lineLimit(1)
                Text(userEmail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            Button("Close menu", systemImage: "xmark", action: onClose)
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("This month").font(.subheadline).foregroundStyle(.white.opacity(0.8))
            Text(summary.spent.formatted(.currency(code: "INR").precision(.fractionLength(0))) + " spent")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
            if let progress = summary.progress, let budget = summary.budget {
                ProgressView(value: progress)
                    .tint(.white)
                Text("of \(budget.formatted(.currency(code: "INR").precision(.fractionLength(0)))) budget")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
            } else {
                Text("No budget set").font(.caption).foregroundStyle(.white.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color("HeroCard").gradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
