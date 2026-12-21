import SwiftUI

struct SignUpView: View {
    @StateObject private var viewModel = SignUpViewModel()
    let onSignUp: (User) -> Void
    let onShowLogin: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    formSection
                    footerSection
                }
                .padding(24)
            }
            .navigationTitle("Create Account")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var formSection: some View {
        VStack(spacing: 16) {
            InputField(title: "Name", placeholder: "Your full name", text: $viewModel.displayName)
            InputField(title: "Email", placeholder: "you@example.com", text: $viewModel.email)
            InputField(title: "Password", placeholder: "Min. 8 characters", text: $viewModel.password, isSecure: true)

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

    private var footerSection: some View {
        HStack {
            Text("Already have an account?")
                .foregroundStyle(.secondary)
            Button("Sign In", action: onShowLogin)
        }
        .font(.subheadline)
    }
}
