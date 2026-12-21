import XCTest
@testable import SpendWise

final class UPIQRCodeTests: XCTestCase {

    func testParsesMerchantCodeWithAmount() throws {
        let code = try XCTUnwrap(UPIQRCode(string: "upi://pay?pa=cafe@okaxis&pn=Blue%20Tokai&am=249.50&tn=Coffee&mc=5814&tr=ORD1"))
        XCTAssertEqual(code.payeeUPI, "cafe@okaxis")
        XCTAssertEqual(code.displayName, "Blue Tokai")
        XCTAssertEqual(code.amount, 249.5)
        XCTAssertEqual(code.note, "Coffee")
        XCTAssertEqual(code.reference, "ORD1")
    }

    func testPersonalCodeWithoutAmountOrName() throws {
        let code = try XCTUnwrap(UPIQRCode(string: "UPI://PAY?PA=friend@ybl"))
        XCTAssertNil(code.amount)
        XCTAssertEqual(code.displayName, "friend@ybl")
    }

    func testRejectsNonUPICodes() {
        XCTAssertNil(UPIQRCode(string: "https://example.com"))
        XCTAssertNil(UPIQRCode(string: "upi://pay?pn=NoAddress"))
        XCTAssertNil(UPIQRCode(string: "upi://pay?pa=missing-at-sign"))
        XCTAssertNil(UPIQRCode(string: "upi://mandate?pa=x@y"))
    }

    func testZeroAmountIsTreatedAsOpen() throws {
        XCTAssertNil(try XCTUnwrap(UPIQRCode(string: "upi://pay?pa=a@b&am=0")).amount)
    }
}
