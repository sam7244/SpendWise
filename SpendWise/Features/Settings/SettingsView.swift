import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel

    init(viewModel: @autoclosure @escaping () -> SettingsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            List {
                if let user = viewModel.currentUser {
                    Section("Account") {
                        LabeledContent("Email", value: user.email)
                        if let name = user.displayName {
                            LabeledContent("Name", value: name)
                        }
                    }
                }

                Section("Sync") {
                    Toggle("Background Sync", isOn: $viewModel.isSyncEnabled)
                    Button {
                        Task { await viewModel.syncNow() }
                    } label: {
                        Label("Sync Now", systemImage: "arrow.clockwise")
                    }
                    .accessibilityLabel("Sync now")
                }

                Section {
                    Button(role: .destructive) {
                        Task { await viewModel.signOut() }
                    } label: {
                        HStack {
                            Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                                .foregroundStyle(.red)
                            Spacer()
                            if viewModel.isSigningOut {
                                ProgressView()
                            }
                        }
                    }
                    .accessibilityLabel("Sign out")
                }

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
