import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    let onSignIn: (User) -> Void
    let onShowSignUp: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    headerSection
                    formSection
                    footerSection
                }
                .padding(24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("SpendWise")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var headerSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "indianrupeesign")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 88, height: 88)
                .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .accessibilityHidden(true)
            Text("Welcome back")
                .font(.title.weight(.bold))
            Text("Sign in to your account")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var formSection: some View {
        VStack(spacing: 16) {
            InputField(
                title: "Email",
                placeholder: "you@example.com",
                text: $viewModel.email,
                keyboardType: .emailAddress,
                contentType: .username
            )
            InputField(
                title: "Password",
                placeholder: "••••••••",
                text: $viewModel.password,
                isSecure: true,
                contentType: .password
            )

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            PrimaryButton(title: "Sign In", isLoading: viewModel.isLoading) {
                Task {
                    if let user = await viewModel.signIn() {
                        onSignIn(user)
                    }
                }
            }
        }
    }

    private var footerSection: some View {
        HStack {
            Text("Don't have an account?")
                .foregroundStyle(.secondary)
            Button("Sign Up", action: onShowSignUp)
        }
        .font(.subheadline)
    }
}
