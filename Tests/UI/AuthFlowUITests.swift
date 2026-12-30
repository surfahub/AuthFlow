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
        XCTAssertEqual(app.textFields["accessCode"].value as? String, "6 of 6 characters entered")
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

    func testAccessibleInputAndWorkingState() {
        let app = XCUIApplication()
        app.launchEnvironment["AUTHFLOW_UI_TEST_SLOW"] = "1"
        app.launch()
        let field = app.secureTextFields["accessCode"]
        XCTAssertTrue(field.exists)
        XCTAssertEqual(field.label, "Demo access code")
        XCTAssertEqual(field.value as? String, "0 of 6 characters entered")
        app.buttons["fillDemo"].tap()
        XCTAssertEqual(field.value as? String, "6 of 6 characters entered")
        XCTAssertNotEqual(field.value as? String, "482619")
        app.buttons["Show demo code"].tap()
        let revealed = app.textFields["accessCode"]
        XCTAssertTrue(revealed.exists)
        XCTAssertEqual(revealed.label, "Demo access code")
        XCTAssertEqual(revealed.value as? String, "6 of 6 characters entered")
        app.buttons["Hide demo code"].tap()
        XCTAssertTrue(field.exists)
        app.buttons["signIn"].tap()
        let working = app.descendants(matching: .any)["workingState"]
        XCTAssertTrue(working.waitForExistence(timeout: 5))
        XCTAssertEqual(working.label, "Signing in")
        XCTAssertEqual(field.value as? String, "6 of 6 characters entered. Unavailable while signing in.")
        app.buttons["cancelRequest"].tap()
        XCTAssertTrue(app.buttons["signIn"].waitForExistence(timeout: 3))
    }

    func testOpeningKeychainLabDoesNotPerformStorageAction() {
        let app = XCUIApplication(); app.launch()
        let lab = app.buttons["keychainLab"]
        if !lab.isHittable { app.swipeUp() }
        lab.tap()
        XCTAssertTrue(app.staticTexts["markerStatus"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["markerStatus"].label.contains("No marker has been read or written"))
        XCTAssertTrue(app.buttons["Create sample"].exists)
        XCTAssertTrue(app.buttons["Read sample"].exists)
        XCTAssertTrue(app.buttons["Update to sample B"].exists)
        XCTAssertTrue(app.buttons["Remove sample"].exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["keychainLab"].exists)
        // No real Keychain action in this UI case. The hosted integration test
        // uses an isolated synthetic service/account and explicitly cleans it.
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
