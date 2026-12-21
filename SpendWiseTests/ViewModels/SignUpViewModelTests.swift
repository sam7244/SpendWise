import XCTest
@testable import SpendWise

@MainActor
final class SignUpViewModelTests: XCTestCase {

    private final class StubAuthRepository: AuthRepository {
        var signUpResult: Result<SignUpResult, Error> = .failure(AuthenticationError.server(message: "unset"))
        private(set) var receivedEmail: String?

        func signIn(email: String, password: String) async throws -> User {
            throw AuthenticationError.invalidCredentials
        }

        func signUp(email: String, password: String, displayName: String) async throws -> SignUpResult {
            receivedEmail = email
            return try signUpResult.get()
        }

        func signOut() async throws {}
        func currentUser() async throws -> User? { nil }
        func refreshSession() async throws {}
    }

    private func makeViewModel(_ repository: StubAuthRepository) -> SignUpViewModel {
        let viewModel = SignUpViewModel(authRepository: repository)
        viewModel.displayName = "Test User"
        viewModel.email = "  person@spendwise.app \n"
        viewModel.password = "longenough"
        return viewModel
    }

    func testConfirmationRequiredDoesNotSignIn() async {
        let repository = StubAuthRepository()
        repository.signUpResult = .success(.confirmationRequired(email: "person@spendwise.app"))
        let viewModel = makeViewModel(repository)

        let user = await viewModel.signUp()

        XCTAssertNil(user, "An account without a session must not enter the app")
        XCTAssertEqual(viewModel.pendingConfirmationEmail, "person@spendwise.app")
        XCTAssertNil(viewModel.errorMessage)
    }

    func testSignedInReturnsUser() async {
        let repository = StubAuthRepository()
        let expected = User(id: "abc", email: "person@spendwise.app", displayName: "Test User", avatarURL: nil)
        repository.signUpResult = .success(.signedIn(expected))
        let viewModel = makeViewModel(repository)

        let user = await viewModel.signUp()

        XCTAssertEqual(user, expected)
        XCTAssertNil(viewModel.pendingConfirmationEmail)
    }

    func testEmailIsTrimmedBeforeSending() async {
        let repository = StubAuthRepository()
        repository.signUpResult = .success(.confirmationRequired(email: "person@spendwise.app"))
        let viewModel = makeViewModel(repository)

        _ = await viewModel.signUp()

        XCTAssertEqual(repository.receivedEmail, "person@spendwise.app")
    }

    func testServerErrorIsShown() async {
        let repository = StubAuthRepository()
        repository.signUpResult = .failure(AuthenticationError.emailRateLimited)
        let viewModel = makeViewModel(repository)

        let user = await viewModel.signUp()

        XCTAssertNil(user)
        XCTAssertEqual(viewModel.errorMessage, AuthenticationError.emailRateLimited.errorDescription)
    }
}
