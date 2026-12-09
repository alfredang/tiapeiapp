import Foundation

/// The academy site this app talks to (the PEI's LMS, /api/mobile/v1).
enum Site {
    static let appName = "TIA PEI LMS"
    static let academy = "Tertiary Infotech Academy"
    static let legalName = "Tertiary Infotech Academy Pte Ltd"
    static let websiteLabel = "tertiaryinfotech.edu.sg"
    static let email = "enquiry@tertiaryinfotech.com"
    /// Class times from the site are Singapore time.
    static let timeZone = TimeZone(identifier: "Asia/Singapore")!
    static let keychainService = "com.tertiaryinfotech.tiapeiapp"

    static var baseURL: URL {
        #if DEBUG
        // Local testing: TIA_BASE_URL=http://localhost:3099 in the scheme or simctl launch environment.
        if let raw = ProcessInfo.processInfo.environment["TIA_BASE_URL"], let url = URL(string: raw) { return url }
        #endif
        return URL(string: "https://www.tertiaryinfotech.edu.sg")!
    }
    static var portalURL: URL { baseURL.appendingPathComponent("learnerlogin") }
    /// The company's privacy and terms pages, the same for every app of the group.
    static let privacyURL = URL(string: "https://www.tertiaryinfotech.com/privacy")!
    static let termsURL = URL(string: "https://www.tertiaryinfotech.com/terms")!
}
