import SwiftUI

// Compact status pill shown under the large title
struct SyncBannerView: View {
    let isSyncing: Bool
    let isOffline: Bool

    var body: some View {
        HStack(spacing: 8) {
            if isOffline {
                Image(systemName: "wifi.slash")
                    .accessibilityHidden(true)
                Text("Offline · changes will sync when connected")
            } else if isSyncing {
                ProgressView()
                    .controlSize(.small)
                Text("Syncing…")
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .accessibilityHidden(true)
                Text("Up to date")
            }
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(isOffline ? Color.orange : Color.secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            isOffline ? Color.orange.opacity(0.15) : Color(.secondarySystemGroupedBackground),
            in: Capsule()
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
