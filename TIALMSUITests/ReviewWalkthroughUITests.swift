import XCTest

/// The App Review walkthrough: launch, sign in with the demo account, every screen of the
/// student view, then the teacher view, then sign out. It is run on a physical iPhone while
/// `xcrun devicectl device capture screen-record` records the screen (see README, Release).
/// The email and code come from TEST_RUNNER_TIA_REVIEW_EMAIL / TEST_RUNNER_TIA_REVIEW_CODE;
/// without them the test is skipped. Set TEST_RUNNER_TIA_WALKTHROUGH=1 to run it.
final class ReviewWalkthroughUITests: XCTestCase {
    private let pause: TimeInterval = 2.5

    func testReviewWalkthrough() throws {
        let env = ProcessInfo.processInfo.environment
        guard env["TIA_WALKTHROUGH"] == "1" else { throw XCTSkip("Walkthrough runs only for the review recording") }
        guard let email = env["TIA_REVIEW_EMAIL"], let code = env["TIA_REVIEW_CODE"], !email.isEmpty, code.count == 6 else {
            throw XCTSkip("No demo account in the environment")
        }
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["TIA_SIGNED_OUT"] = "1"
        app.launch()

        // Sign in with the email code.
        let emailField = app.textFields["Email address"]
        XCTAssertTrue(emailField.waitForExistence(timeout: 15))
        rest()
        focus(emailField)
        // Return ("Go") sends the code: the keyboard's AutoFill suggestion can cover the button.
        emailField.typeText(email + "\n")
        let codeField = app.textFields["6-digit code"]
        if !codeField.waitForExistence(timeout: 8) {
            let send = app.buttons["Email me a code"]
            if send.isHittable { send.tap() }
        }
        XCTAssertTrue(codeField.waitForExistence(timeout: 20))
        rest()
        focus(codeField)
        codeField.typeText(code)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Not signed in")

        // The app remembers the last "View as" choice: start the walkthrough in the student view.
        if !app.tabBars.buttons["Certificates"].waitForExistence(timeout: 5) {
            tab(app, "Account")
            let student = segment(app, "Student")
            if student.waitForExistence(timeout: 5) { student.tap(); rest() }
            tab(app, "Home")
        }

        // Student view: Home, the class and its four sections.
        let demo = NSPredicate(format: "label CONTAINS[c] 'Demo Class'")
        XCTAssertTrue(app.staticTexts.containing(demo).firstMatch.waitForExistence(timeout: 20))
        rest(3)
        app.swipeUp(); rest(); app.swipeDown(); rest(1)
        walkClass(app)

        tab(app, "Calendar")
        app.swipeUp(); rest(); app.swipeDown(); rest(1)
        tab(app, "Certificates")
        tab(app, "Account")

        // Teacher view (the demo account also teaches the demo class).
        let teacher = segment(app, "Teacher")
        if teacher.waitForExistence(timeout: 5) {
            teacher.tap()
            rest()
            tab(app, "Home")
            rest()
            walkClass(app)
            tab(app, "Account")
            let student = segment(app, "Student")
            if student.waitForExistence(timeout: 5) { student.tap(); rest() }
        }

        // Switching the view reopens Home; sign out from Account.
        tab(app, "Account")

        // Sign out.
        let signOut = app.buttons["Sign out"].firstMatch
        for _ in 0..<4 where !(signOut.isHittable && signOut.frame.maxY < app.tabBars.firstMatch.frame.minY) { app.swipeUp(); rest(1) }
        signOut.tap()
        rest(1)
        // Confirm in the dialog ("Sign out of TIA LMS?").
        let confirm = app.sheets.buttons["Sign out"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "No sign-out confirmation")
        confirm.tap()
        XCTAssertTrue(app.textFields["Email address"].waitForExistence(timeout: 15))
        rest(3)
    }

    private func walkClass(_ app: XCUIApplication) {
        // The class card under "My classes" (the "This week" rows also name the class).
        let demo = NSPredicate(format: "label BEGINSWITH[c] 'Demo Class'")
        let button = app.buttons.matching(demo).firstMatch
        let text = app.staticTexts.matching(demo).firstMatch
        if button.waitForExistence(timeout: 10) {
            button.tap()
        } else {
            XCTAssertTrue(text.waitForExistence(timeout: 10), "No class card. Screen: \(app.debugDescription.prefix(3000))")
            text.tap()
        }
        XCTAssertTrue(segment(app, "Overview").waitForExistence(timeout: 20), "Class did not open")
        rest()
        app.swipeUp(); rest(); app.swipeDown(); rest(1)
        for section in ["Timetable", "Notices", "Courseware"] {
            segment(app, section).tap()
            rest()
            if section == "Timetable" { app.swipeUp(); rest(); app.swipeDown(); rest(1) }
        }
        app.navigationBars.buttons.firstMatch.tap()
        rest(1)
    }

    /// A segment of a segmented picker (exposed as a plain button on recent iOS).
    private func segment(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        let inControl = app.segmentedControls.buttons[name]
        return inControl.exists ? inControl : app.buttons[name].firstMatch
    }

    private func focus(_ field: XCUIElement) {
        for _ in 0..<5 {
            field.tap()
            if (field.value(forKey: "hasKeyboardFocus") as? Bool) == true { return }
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    private func tab(_ app: XCUIApplication, _ name: String) {
        app.tabBars.buttons[name].tap()
        rest()
    }

    private func rest(_ seconds: TimeInterval? = nil) {
        Thread.sleep(forTimeInterval: seconds ?? pause)
    }
}
