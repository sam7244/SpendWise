import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system

    init(viewModel: @autoclosure @escaping () -> SettingsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            List {
                if let user = viewModel.currentUser {
                    Section {
                        HStack(spacing: 14) {
                            Text(String((user.displayName ?? user.email).prefix(1)).uppercased())
                                .font(.title2.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 56, height: 56)
                                .background(Color("HeroCard").gradient, in: Circle())
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(user.displayName ?? "SpendWise user").font(.headline)
                                Text(user.email).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 6)
                        .accessibilityElement(children: .combine)
                    }
                    Section("Account") {
                        LabeledContent("Email", value: user.email)
                        if let name = user.displayName {
                            LabeledContent("Name", value: name)
                        }
                    }
                }

                Section("Appearance") {
                    Picker(selection: $theme) {
                        ForEach(AppTheme.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    } label: {
                        Label("Theme", systemImage: "circle.lefthalf.filled")
                    }
                    .pickerStyle(.menu)
                }

                Section("Sync") {
                    Toggle(isOn: $viewModel.isSyncEnabled) {
                        Label("Background Sync", systemImage: "arrow.triangle.2.circlepath")
                    }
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
            .themedListBackground()
            .navigationTitle("Settings")
            .mainScreenChrome()
        }
    }
}
