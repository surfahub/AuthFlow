import XCTest

@MainActor
final class AuthFlowUITests: XCTestCase {
    func testValidationRejectionRetryAndSignOut() {
        let app = XCUIApplication(); app.launch()
        XCTAssertTrue(app.staticTexts["Welcome back."].exists)
        capture(app, "signed-out")
        app.buttons["signIn"].tap()
        XCTAssertTrue(app.staticTexts["authError"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["authError"].label.contains("example.test"))
        app.buttons["fillRejected"].tap()
        XCTAssertTrue(app.secureTextFields["accessCode"].exists)
        XCTAssertNotEqual(app.secureTextFields["accessCode"].value as? String, "000000")
        app.buttons["Show demo code"].tap()
        XCTAssertEqual(app.textFields["accessCode"].value as? String, "000000")
        app.buttons["Hide demo code"].tap()
        XCTAssertTrue(app.secureTextFields["accessCode"].exists)
        app.buttons["signIn"].tap()
        XCTAssertTrue(app.staticTexts["authError"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["authError"].label.contains("rejected"))
        XCTAssertTrue(app.buttons["signIn"].label.contains("Retry"))
        capture(app, "rejected")
        app.buttons["fillDemo"].tap()
        app.buttons["signIn"].tap()
        XCTAssertTrue(app.staticTexts["authenticatedHeading"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["activeIdentity"].label, "alex@example.test")
        capture(app, "authenticated")
        app.buttons["signOut"].tap()
        XCTAssertTrue(app.staticTexts["Welcome back."].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["signIn"].exists)
    }

    func testWorkingRequestCanBeCancelled() {
        let app = XCUIApplication(); app.launchEnvironment["AUTHFLOW_UI_TEST_SLOW"] = "1"; app.launch()
        app.buttons["fillDemo"].tap()
        app.buttons["signIn"].tap()
        let cancel = app.buttons["cancelRequest"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        capture(app, "working")
        cancel.tap()
        XCTAssertTrue(app.buttons["signIn"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["authenticatedHeading"].exists)
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
