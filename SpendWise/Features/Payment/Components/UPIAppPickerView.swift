import SwiftUI

struct UPIAppPickerView: View {
    let onSelect: (UPIApp) -> Void

    private var installedApps: [UPIApp] {
        UPIApp.installedApps.isEmpty ? [.generic] : UPIApp.installedApps + [.generic]
    }

    var body: some View {
        NavigationStack {
            List(installedApps) { app in
                Button {
                    onSelect(app)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "indianrupeesign.circle.fill")
                            .font(.title2)
                            .foregroundColor(.accentColor)
                            .accessibilityHidden(true)
                        Text(app.displayName)
                            .font(.body)
                    }
                    .padding(.vertical, 4)
                }
                .accessibilityLabel("Pay with \(app.displayName)")
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Choose UPI App")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
