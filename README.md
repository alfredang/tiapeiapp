# TIA LMS (iOS)

The learning app of Tertiary Infotech Academy, a Private Education Institution in Singapore, for its students and teachers. It talks to the academy's LMS at https://www.tertiaryinfotech.edu.sg (`/api/mobile/v1`).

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

The app stores only the sign-in token (Keychain) and the chosen view on the device. It has no analytics, advertising or tracking. Privacy policy: https://www.tertiaryinfotech.edu.sg/privacy

© 2026 Tertiary Infotech Academy Pte Ltd
