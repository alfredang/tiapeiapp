import SafariServices
import SwiftUI
import UIKit

/// The academy's back-office look: pale blue page, white surfaces, navy ink, blue actions.
enum Theme {
    private static func dyn(_ light: UInt32, _ dark: UInt32, alpha: CGFloat = 1, darkAlpha: CGFloat? = nil) -> Color {
        Color(UIColor { t in
            let dk = t.userInterfaceStyle == .dark
            let hex = dk ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: dk ? (darkAlpha ?? alpha) : alpha)
        })
    }

    static let page = dyn(0xEEF3FB, 0x0B1220)
    static let surface = dyn(0xFFFFFF, 0x111A2E)
    static let ink = dyn(0x0F1D47, 0xE5EAF5)
    static let muted = dyn(0x5B6785, 0x94A3B8)
    static let line = dyn(0x0F1D47, 0x94A3B8, alpha: 0.10, darkAlpha: 0.16)
    static let action = Color.accentColor
    static let ok = dyn(0x047857, 0x34D399)
    static let warn = dyn(0x92400E, 0xFBBF24)
    static let bad = dyn(0xB91C1C, 0xF87171)
    static let navyTop = Color(red: 13 / 255, green: 62 / 255, blue: 145 / 255)
    static let navyBottom = Color(red: 10 / 255, green: 45 / 255, blue: 111 / 255)
}

struct Card<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line))
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .kerning(0.6)
            .foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

struct Chip: View {
    let text: String
    var color: Color = Theme.action
    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12), in: Capsule())
    }
}

struct ProgressBar: View {
    let percent: Int
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line)
                Capsule().fill(Theme.action).frame(width: max(0, min(1, CGFloat(percent) / 100)) * geo.size.width)
            }
        }
        .frame(height: 8)
        .accessibilityLabel("\(percent) percent complete")
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Theme.action.opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.45), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.action)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Theme.action.opacity(configuration.isPressed ? 0.2 : 0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Loading, error with retry, or empty text for a screen that loads from the server.
struct StateView: View {
    let loading: Bool
    let error: String?
    var retry: (() -> Void)?
    var body: some View {
        if let error {
            VStack(spacing: 12) {
                Image(systemName: "wifi.exclamationmark").font(.title).foregroundStyle(Theme.muted)
                Text(error).font(.subheadline).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                if let retry { Button("Try again", action: retry).buttonStyle(.bordered) }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
        } else if loading {
            ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
        }
    }
}

struct EmptyNote: View {
    let icon: String
    let title: String
    let text: String
    var body: some View {
        Card {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title2).foregroundStyle(Theme.muted)
                Text(title).font(.headline).foregroundStyle(Theme.ink)
                Text(text).font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }
}

/// A web page shown inside the app (certificates, courseware).
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

struct WebLink: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
    /// Only http(s) links are opened; anything else from the server is ignored.
    init?(_ raw: String?) {
        guard let raw, let url = URL(string: raw.trimmingCharacters(in: .whitespaces)),
              let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http" else { return nil }
        self.url = url
    }
}

/// "Module 2: CompTIA Security+" — course module titles often carry their own "Module N" prefix.
func moduleLabel(_ no: Int, _ title: String?) -> String {
    guard let title, !title.isEmpty else { return "Module \(no)" }
    if title.range(of: #"^\s*module\s*\d+"#, options: [.regularExpression, .caseInsensitive]) != nil { return title }
    return "Module \(no): \(title)"
}

func attendanceLabel(_ status: String?) -> (String, Color)? {
    switch status {
    case "present": return ("Present", Theme.ok)
    case "late": return ("Late", Theme.warn)
    case "absent": return ("Absent", Theme.bad)
    case "excused": return ("Excused", Theme.muted)
    default: return nil
    }
}

func resultLabel(_ result: String?) -> (String, Color) {
    switch result {
    case "C": return ("Competent", Theme.ok)
    case "NYC": return ("Not yet competent", Theme.bad)
    default: return ("Pending", Theme.muted)
    }
}
