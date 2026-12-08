import Foundation

struct User: Codable, Equatable {
    let id: Int
    let name: String
    let email: String
    var phone: String?
    var photoUrl: String?
    var roles: [String]
    var activeRole: String?

    /// The views this app offers the user.
    var appRoles: [String] { ["student", "teacher"].filter { roles.contains($0) } }
}

struct OkReply: Decodable { let ok: Bool? }
struct AuthReply: Decodable { let token: String; let user: User }
struct MeReply: Decodable { let user: User }

struct ModuleRef: Decodable, Hashable { let no: Int; let title: String }

struct ClassSummary: Decodable, Identifiable, Hashable {
    let id: Int
    let runCode: String?
    let title: String
    let courseTitle: String?
    let status: String?
    let mode: String?
    let startDate: String?
    let endDate: String?
    let schedule: String?
    let meetingUrl: String?
    let percent: Int
    let totalSessions: Int
    let heldSessions: Int
    let modulesDone: Int
    let modulesTotal: Int
    let currentModule: ModuleRef?
}

struct ClassesReply: Decodable { let view: String?; let classes: [ClassSummary] }

struct ExamResult: Decodable, Identifiable, Hashable {
    let id: Int
    let title: String
    let result: String?
}

struct ModuleProgress: Decodable, Identifiable, Hashable {
    let id: Int
    let no: Int
    let title: String
    let start: String?
    let end: String?
    let total: Int
    let held: Int
    let attended: Int
    let state: String
    let exams: [ExamResult]
    let competent: Bool
    let certificateId: Int?
}

struct ClassInfo: Decodable {
    let id: Int
    let runCode: String?
    let title: String
    let courseTitle: String?
    let status: String?
    let mode: String?
    let startDate: String?
    let endDate: String?
    let schedule: String?
    let venue: String?
    let meetingUrl: String?
    let whatsappUrl: String?
}

struct Progress: Decodable {
    let percent: Int
    let totalSessions: Int
    let heldSessions: Int
    let modules: [ModuleProgress]
    let finalExams: [ExamResult]
    let finalCertificateId: Int?
}

struct ClassSession: Decodable, Identifiable, Hashable {
    let id: Int
    let date: String
    let startTime: String?
    let endTime: String?
    let title: String?
    let moduleNo: Int?
    let attendance: String?
}

struct Announcement: Decodable, Identifiable {
    let id: Int
    let title: String
    let body: String?
    let linkUrl: String?
    let createdAt: String?
}

struct Material: Decodable, Identifiable {
    let id: Int
    let title: String
    let url: String
    let audience: String?
}

struct ClassDetail: Decodable {
    let view: String?
    let `class`: ClassInfo
    let progress: Progress
    let sessions: [ClassSession]
    let announcements: [Announcement]
    let materials: [Material]
}

struct CalendarSession: Decodable, Identifiable, Hashable {
    let id: Int
    let classId: Int
    let classTitle: String
    let runCode: String?
    let date: String
    let startTime: String?
    let endTime: String?
    let title: String?
    let moduleNo: Int?
    let moduleTitle: String?
    let meetingUrl: String?
}

struct CalendarReply: Decodable { let from: String; let to: String; let sessions: [CalendarSession] }

struct Certificate: Decodable, Identifiable {
    let id: Int
    let type: String
    let title: String
    let courseTitle: String?
    let runCode: String?
    let certNo: String
    let issuedAt: String?
}

struct CertificatesReply: Decodable { let certificates: [Certificate] }
struct LinkReply: Decodable { let url: String }

/// Dates and times as the site sends them ("2026-12-08", "19:00"), shown in Singapore time.
enum Day {
    private static let parser: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = Site.timeZone
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_SG")
        f.timeZone = Site.timeZone
        f.dateFormat = format
        return f
    }

    private static let long = formatter("EEE, d MMM yyyy")
    private static let short = formatter("d MMM yyyy")
    private static let weekday = formatter("EEE")
    private static let dayNo = formatter("d")
    private static let month = formatter("MMM")

    static func date(_ raw: String?) -> Date? { raw.flatMap { parser.date(from: String($0.prefix(10))) } }
    static func today() -> String { parser.string(from: Date()) }
    static func plus(_ days: Int, from raw: String? = nil) -> String {
        let base = date(raw) ?? Date()
        return parser.string(from: base.addingTimeInterval(Double(days) * 86400))
    }

    static func long(_ raw: String?) -> String { date(raw).map(long.string) ?? (raw ?? "") }
    static func short(_ raw: String?) -> String { date(raw).map(short.string) ?? (raw ?? "") }
    static func weekday(_ raw: String?) -> String { date(raw).map(weekday.string)?.uppercased() ?? "" }
    static func dayNo(_ raw: String?) -> String { date(raw).map(dayNo.string) ?? "" }
    static func month(_ raw: String?) -> String { date(raw).map(month.string)?.uppercased() ?? "" }

    /// "19:00:00" → "7:00 pm".
    static func time(_ raw: String?) -> String {
        guard let raw, raw.count >= 4 else { return "" }
        let parts = raw.split(separator: ":")
        guard parts.count >= 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return raw }
        let hour = h % 12 == 0 ? 12 : h % 12
        return String(format: "%d:%02d %@", hour, m, h < 12 ? "am" : "pm")
    }

    static func times(_ start: String?, _ end: String?) -> String {
        let a = time(start), b = time(end)
        if a.isEmpty { return "" }
        return b.isEmpty ? a : "\(a) – \(b)"
    }

    static func range(_ start: String?, _ end: String?) -> String {
        let a = short(start), b = short(end)
        if a.isEmpty { return b }
        return b.isEmpty || a == b ? a : "\(a) – \(b)"
    }

    /// An ISO timestamp ("2026-12-08T03:04:05.000Z") as a Singapore date.
    static func stamp(_ raw: String?) -> String {
        guard let raw else { return "" }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let d = iso.date(from: raw) ?? ISO8601DateFormatter().date(from: raw)
        return d.map(short.string) ?? String(raw.prefix(10))
    }
}
