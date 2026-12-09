import XCTest

/// Signs in on the real sign-in screen with the App Review demo account.
/// The email and code come from the environment (TEST_RUNNER_TIA_REVIEW_EMAIL and
/// TEST_RUNNER_TIA_REVIEW_CODE on the xcodebuild command line); without them the test is skipped.
final class SignInUITests: XCTestCase {
    func testDemoAccountSignsInAndSeesItsClass() throws {
        let env = ProcessInfo.processInfo.environment
        guard let email = env["TIA_REVIEW_EMAIL"], let code = env["TIA_REVIEW_CODE"], !email.isEmpty, code.count == 6 else {
            throw XCTSkip("No demo account in the environment")
        }
        let app = XCUIApplication()
        app.launchEnvironment["TIA_SIGNED_OUT"] = "1"
        app.launch()

        let emailField = app.textFields["Email address"]
        XCTAssertTrue(emailField.waitForExistence(timeout: 15))
        focus(emailField)
        emailField.typeText(email)
        app.buttons["Email me a code"].tap()

        let codeField = app.textFields["6-digit code"]
        XCTAssertTrue(codeField.waitForExistence(timeout: 20), "The code step did not appear")
        focus(codeField)
        codeField.typeText(code)

        // Six digits sign in by themselves; the tab bar means the app is signed in.
        let signedIn = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        let seen = app.staticTexts.allElementsBoundByIndex.prefix(12).map(\.label).joined(separator: " | ")
        XCTAssertTrue(signedIn, "Not signed in. On screen: \(seen)")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'Demo'")).firstMatch.waitForExistence(timeout: 20), "The demo class is not shown")
    }

    func testSignInScreenRefusesAnUnknownEmail() {
        let app = XCUIApplication()
        app.launchEnvironment["TIA_SIGNED_OUT"] = "1"
        app.launch()
        let emailField = app.textFields["Email address"]
        XCTAssertTrue(emailField.waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["Email me a code"].isEnabled)
        emailField.tap()
        emailField.typeText("nobody-\(Int.random(in: 1000...9999))@example.com")
        app.buttons["Email me a code"].tap()
        XCTAssertFalse(app.textFields["6-digit code"].waitForExistence(timeout: 8), "An unknown email must not reach the code step")
    }

    /// Tap until the field has keyboard focus (the first tap can land before the field is ready).
    private func focus(_ field: XCUIElement) {
        for _ in 0..<5 {
            field.tap()
            if (field.value(forKey: "hasKeyboardFocus") as? Bool) == true { return }
            Thread.sleep(forTimeInterval: 0.5)
        }
    }
}
