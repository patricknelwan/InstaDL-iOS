import XCTest

final class InstaDL_iOSUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHomeScreenRendersInputAndFetchButton() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.textFields["Instagram URL input"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Fetch media"].exists)
    }
}
