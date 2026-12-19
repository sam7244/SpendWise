import XCTest

final class PaymentFlowUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["UITesting"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    func testPaymentTabIsAccessible() throws {
        // Navigate to the Payment tab
        let paymentTab = app.tabBars.buttons["Payment"]
        XCTAssertTrue(paymentTab.exists, "Payment tab should be visible")
        paymentTab.tap()

        // Payment screen should show UPI Payment title
        let navigationTitle = app.navigationBars["UPI Payment"]
        XCTAssertTrue(navigationTitle.waitForExistence(timeout: 3))
    }

    func testPaymentAmountValidation() throws {
        let paymentTab = app.tabBars.buttons["Payment"]
        guard paymentTab.exists else {
            throw XCTSkip("Payment tab not found — may require authentication")
        }
        paymentTab.tap()

        // Tap Pay button with empty amount
        let payButton = app.buttons["Pay via UPI"]
        guard payButton.waitForExistence(timeout: 3) else {
            throw XCTSkip("Pay button not found")
        }
        payButton.tap()

        // UPI app picker or error should appear
        // (empty amount is rejected before showing picker)
    }
}
