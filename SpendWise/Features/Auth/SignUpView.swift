import SwiftUI

struct SignUpView: View {
    @StateObject private var viewModel = SignUpViewModel()
    let onSignUp: (User) -> Void
    let onShowLogin: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if let confirmationEmail = viewModel.pendingConfirmationEmail {
                        confirmationSection(email: confirmationEmail)
                    } else {
                        formSection
                        footerSection
                    }
                }
                .padding(24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Create Account")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var formSection: some View {
        VStack(spacing: 16) {
            InputField(
                title: "Name",
                placeholder: "Your full name",
                text: $viewModel.displayName,
                contentType: .name
            )
            InputField(
                title: "Email",
                placeholder: "you@example.com",
                text: $viewModel.email,
                keyboardType: .emailAddress,
                contentType: .emailAddress
            )
            InputField(
                title: "Password",
                placeholder: "Min. 8 characters",
                text: $viewModel.password,
                isSecure: true,
                contentType: .newPassword
            )

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            PrimaryButton(title: "Create Account", isLoading: viewModel.isLoading) {
                Task {
                    if let user = await viewModel.signUp() {
                        onSignUp(user)
                    }
                }
            }
        }
    }

    private func confirmationSection(email: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "envelope.badge.fill")
                .font(.largeTitle)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text("Confirm your email")
                .font(.title2.bold())
            Text("We sent a confirmation link to \(email). Open it on this device, then sign in.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            PrimaryButton(title: "Back to Sign In", isLoading: false, action: onShowLogin)
        }
        .padding(.top, 32)
    }

    private var footerSection: some View {
        HStack {
            Text("Already have an account?")
                .foregroundStyle(.secondary)
            Button("Sign In", action: onShowLogin)
        }
        .font(.subheadline)
    }
}
