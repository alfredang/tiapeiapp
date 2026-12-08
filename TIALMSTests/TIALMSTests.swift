import XCTest
@testable import TIA_LMS

final class TIALMSTests: XCTestCase {
    func testModuleLabelKeepsATitleThatAlreadyNamesTheModule() {
        XCTAssertEqual(moduleLabel(2, "Module 2: Network Security"), "Module 2: Network Security")
        XCTAssertEqual(moduleLabel(2, "Network Security"), "Module 2: Network Security")
        XCTAssertEqual(moduleLabel(3, nil), "Module 3")
        XCTAssertEqual(moduleLabel(3, ""), "Module 3")
    }

    func testResultAndAttendanceLabels() {
        XCTAssertEqual(resultLabel("C").0, "Competent")
        XCTAssertEqual(resultLabel("NYC").0, "Not yet competent")
        XCTAssertEqual(resultLabel(nil).0, "Pending")
        XCTAssertEqual(attendanceLabel("late")?.0, "Late")
        XCTAssertNil(attendanceLabel(nil))
    }

    func testDaysAreReadInSingaporeTime() {
        XCTAssertEqual(Day.plus(1, from: "2026-12-31"), "2027-01-01")
        XCTAssertEqual(Day.plus(-1, from: "2026-03-01"), "2026-02-28")
        XCTAssertNotNil(Day.date("2026-12-08T19:00:00"))
        XCTAssertNil(Day.date("not a date"))
        XCTAssertTrue(Day.long("2026-12-08").contains("8 Dec 2026"))
    }

    func testSignInReplyDecodes() throws {
        let json = #"{"token":"m1.1.2.x","user":{"id":7,"name":"A Student","email":"a@example.com","phone":null,"photoUrl":null,"roles":["student"],"activeRole":"student"}}"#
        let reply = try JSONDecoder().decode(AuthReply.self, from: Data(json.utf8))
        XCTAssertEqual(reply.user.id, 7)
        XCTAssertEqual(reply.user.roles, ["student"])
    }

    func testPolicyLinksAreTheCompanyPages() {
        XCTAssertEqual(Site.privacyURL.absoluteString, "https://www.tertiaryinfotech.com/privacy")
        XCTAssertEqual(Site.termsURL.absoluteString, "https://www.tertiaryinfotech.com/terms")
    }
}
