import XCTest
@testable import SpendWise

@MainActor
final class PaymentViewModelTests: XCTestCase {

    func testInitialStateIsIdle() {
        let viewModel = PaymentViewModel(
            initiateUseCase: InitiateUPIPaymentUseCase(),
            verifyUseCase: VerifyUPIPaymentUseCase()
        )
        if case .idle = viewModel.state {
            // Passes
        } else {
            XCTFail("Initial state should be .idle")
        }
    }

    func testCancelResetsToIdle() {
        let viewModel = PaymentViewModel(
            initiateUseCase: InitiateUPIPaymentUseCase(),
            verifyUseCase: VerifyUPIPaymentUseCase()
        )
        viewModel.cancel()
        if case .idle = viewModel.state {
            // Passes
        } else {
            XCTFail("State after cancel should be .idle")
        }
    }

    func testAmountValidation() async {
        let viewModel = PaymentViewModel(
            initiateUseCase: InitiateUPIPaymentUseCase(),
            verifyUseCase: VerifyUPIPaymentUseCase()
        )
        viewModel.amount = "invalid"
        await viewModel.initiatePayment(via: .generic)

        // Invalid amount should not change state from idle
        if case .idle = viewModel.state {
            // Passes — invalid amount was rejected
        } else if case .awaitingCallback = viewModel.state {
            XCTFail("Should not proceed with invalid amount")
        }
    }
}
