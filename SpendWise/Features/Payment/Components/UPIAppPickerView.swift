import SwiftUI

struct UPIAppPickerView: View {
    let onSelect: (UPIApp) -> Void

    private var installedApps: [UPIApp] {
        UPIApp.installedApps.isEmpty ? [.generic] : UPIApp.installedApps + [.generic]
    }

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(installedApps) { app in
                        Button {
                            onSelect(app)
                        } label: {
                            VStack(spacing: 10) {
                                IconBadge(
                                    systemName: app == .generic ? "qrcode" : "indianrupeesign.circle.fill",
                                    tint: .accentColor,
                                    size: 48
                                )
                                Text(app.displayName)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 110)
                            .cardStyle(padding: 12)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Pay with \(app.displayName)")
                    }
                }
                .padding(CardMetrics.screenPadding)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Pay with")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
