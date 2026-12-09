# TIA PEI LMS (iOS)

TIA PEI LMS (called TIA LMS until build 2) is the learning app of Tertiary Infotech Academy, a Private Education Institution in Singapore, for its students and teachers. It talks to the academy's LMS at https://www.tertiaryinfotech.edu.sg (`/api/mobile/v1`).

- **Sign in** with a 6-digit code sent by email (no password). Accounts are created by the academy on enrolment.
- **Home**: this week's sessions and your classes, each with its progress across the course modules.
- **Class**: module timeline with assessment results, the full timetable with your attendance, notices and courseware; one tap to join the live class or the class WhatsApp group.
- **My Calendar**: every upcoming session, by month, tagged with its module (Singapore time).
- **Certificates** (students): one certificate per module and the final certificate, each opened as a page you can print or save as PDF.
- **Account**: switch between the Student and Teacher view when you hold both roles; sign out.

## Build

SwiftUI, iOS 17+, iPhone only, no third-party packages. The project file is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
xcodegen generate
xcodebuild -project TIALMS.xcodeproj -scheme TIALMS -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd build
```

Bundle id `com.tertiaryinfotech.tiapeiapp`. The app icon is drawn by `swift scripts/make_icon.swift <out.png> [size]`.

## Layout

| File | What it holds |
|---|---|
| `TIALMS/Site.swift` | Site address, contact and time zone |
| `TIALMS/API.swift` | JSON client, bearer token in the Keychain |
| `TIALMS/Models.swift` | API models and date formatting |
| `TIALMS/TIALMSApp.swift` | Session, root view and tabs |
| `TIALMS/SignInView.swift` | Email-code sign-in |
| `TIALMS/HomeView.swift`, `ClassView.swift`, `CalendarView.swift`, `CertificatesView.swift`, `AccountView.swift` | The screens |
| `TIALMS/Theme.swift` | Colours and shared views |
| `TIALMSTests/`, `TIALMSUITests/` | Unit tests; UI tests for sign-in and the App Review walkthrough |
| `scripts/make_icon.swift` | Draws the app icon |
| `scripts/record_review_walkthrough.sh`, `scripts/record_ios_screen.swift` | Record the App Review walkthrough on a physical device |
| `store/` | App Store text, screenshots and the App Review notes (`review_notes.txt`) |

## Debug hooks (debug builds only)

Launch-environment values for simulator checks and store screenshots; release builds ignore them.

| Variable | Effect |
|---|---|
| `TIA_BASE_URL` | Use another server, e.g. `http://localhost:3099` |
| `TIA_TOKEN`, `TIA_ROLE` | Sign in with a token as `student` or `teacher` |
| `TIA_SIGNED_OUT` | Start signed out |
| `TIA_TAB` | `home`, `calendar`, `certificates` or `account` |
| `TIA_CLASS`, `TIA_CLASS_TAB` | Open a class id on `Overview`, `Timetable`, `Notices` or `Courseware` |

With `simctl launch`, prefix each with `SIMCTL_CHILD_`.

## Privacy

The app stores only the sign-in token (Keychain) and the chosen view on the device. It has no analytics, advertising or tracking. Privacy policy: https://www.tertiaryinfotech.com/privacy · Terms: https://www.tertiaryinfotech.com/terms

© 2026 Tertiary Infotech Academy Pte Ltd

## Tests

```bash
xcodegen generate
xcodebuild test -project TIALMS.xcodeproj -scheme TIALMS -destination 'platform=iOS Simulator,name=TIA LMS iPhone 17 Pro'
```

Run tests with normal signing: an unsigned build (`CODE_SIGNING_ALLOWED=NO`) cannot write the Keychain, so sign-in fails. The UI tests sign in with the App Review demo account, read from `TEST_RUNNER_TIA_REVIEW_EMAIL` and `TEST_RUNNER_TIA_REVIEW_CODE`; without them they are skipped. `ReviewWalkthroughUITests` runs only with `TEST_RUNNER_TIA_WALKTHROUGH=1` (see Release).

## Release

Version 1.0 (1) was submitted to App Review on 8 Dec 2026 (App Store Connect app 6844413481). On 8 Dec Apple asked for more information (Guideline 2.1): a screen recording on a physical device, and answers that now live in `store/review_notes.txt` (the App Review notes). The review account `appreview@tertiaryinfotech.com` is a student of the demo class C900001 and also its teacher (ai-pei `src/lib/review-login.ts`), so reviewers can see both views through Account > View as.

On 9 Dec 2026 the app was renamed TIA PEI LMS (home screen, sign-in logo, App Store name) and 1.0 (2) was submitted with the walkthrough recording (iPhone 18 Pro, iOS 27.2.1) attached to the review details through the API (appStoreReviewAttachments) and the answers in `store/review_notes.txt`. Recording on the iPhone used `scripts/record_ios_screen.swift` over USB; the video is cut to start at app launch and checked frame by frame for personal data before it is sent.

Recording the walkthrough on an iPhone (paired over Wi-Fi or cable, unlocked, screen on):

```bash
xcodebuild build-for-testing -project TIALMS.xcodeproj -scheme TIALMS -destination 'generic/platform=iOS' \
  -derivedDataPath build/devtest -allowProvisioningUpdates
scripts/record_review_walkthrough.sh <iphone-udid> build/review-walkthrough.mp4
```

It runs `ReviewWalkthroughUITests` (launch, sign-in, student view, teacher view, sign-out) while `xcrun devicectl device capture screen-record` records the device's screen. Some devices refuse that capture ("Screen Recording is not supported"); for a device on a USB cable, record with `swift scripts/record_ios_screen.swift <out.mov> "ios device"` instead (QuickTime's capture path; `touch <out.mov>.stop` ends it) and run the test alongside. iPadOS asks for Touch ID ("Enable UI Automation") before a UI test can drive the device; approve it once, or turn on Settings > Developer > Enable UI Automation. The demo sign-in is rate-limited to 5 codes per 10 minutes per IP. Store text and screenshots are in `store/`; release notes in `CHANGELOG.md`. Archive with the `TIA LMS App Store` profile and export with `ExportOptions.plist`. API keys and the demo account live in `.env`, which is not committed.
