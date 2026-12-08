import SwiftUI

/// Profile, the student / teacher view switch, links and sign-out.
struct AccountView: View {
    @EnvironmentObject private var session: Session
    @Environment(\.openURL) private var openURL
    @State private var confirmSignOut = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let user = session.user {
                    Card {
                        HStack(spacing: 14) {
                            Avatar(user: user)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(user.name).font(.headline).foregroundStyle(Theme.ink)
                                Text(user.email).font(.subheadline).foregroundStyle(Theme.muted)
                                if let phone = user.phone, !phone.isEmpty { Text(phone).font(.caption).foregroundStyle(Theme.muted) }
                            }
                        }
                    }

                    if user.appRoles.count > 1 {
                        SectionTitle("View as")
                        Card {
                            VStack(alignment: .leading, spacing: 8) {
                                Picker("View as", selection: Binding(get: { session.role }, set: { session.switchRole($0) })) {
                                    ForEach(user.appRoles, id: \.self) { Text($0.capitalized).tag($0) }
                                }
                                .pickerStyle(.segmented)
                                Text("You hold both roles. Switch to see your classes as a student or as a teacher.")
                                    .font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }

                SectionTitle("More")
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        row("globe", "Open the web portal", "Exams, attendance sign-in, fees and your profile") { openURL(Site.portalURL) }
                        Divider().overlay(Theme.line)
                        row("envelope", "Contact the academy", Site.email) {
                            if let url = URL(string: "mailto:\(Site.email)") { openURL(url) }
                        }
                        Divider().overlay(Theme.line)
                        row("hand.raised", "Privacy policy", nil) { openURL(Site.privacyURL) }
                        Divider().overlay(Theme.line)
                        row("doc.text", "Terms of use", nil) { openURL(Site.termsURL) }
                    }
                }

                Button(role: .destructive) { confirmSignOut = true } label: {
                    Text("Sign out").font(.body.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 48)
                }
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line))

                VStack(spacing: 2) {
                    Text("\(Site.appName) \(version)")
                    Text(Site.legalName)
                }
                .font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
            }
            .padding(16)
        }
        .background(Theme.page)
        .navigationTitle("Account")
        .confirmationDialog("Sign out of \(Site.appName)?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { session.signOut() }
        }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "") (\(info?["CFBundleVersion"] as? String ?? ""))"
    }

    private func row(_ icon: String, _ title: String, _ subtitle: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).frame(width: 24).foregroundStyle(Theme.action)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    if let subtitle { Text(subtitle).font(.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.leading) }
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.footnote).foregroundStyle(Theme.muted)
            }
            .padding(14)
        }
        .buttonStyle(.plain)
    }
}

private struct Avatar: View {
    let user: User

    var body: some View {
        Group {
            if let link = WebLink(user.photoUrl) {
                AsyncImage(url: link.url) { phase in
                    if let image = phase.image { image.resizable().scaledToFill() } else { initials }
                }
            } else {
                initials
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private var initials: some View {
        ZStack {
            Theme.action
            Text(user.name.split(separator: " ").prefix(2).compactMap { $0.first }.map(String.init).joined().uppercased())
                .font(.headline).foregroundStyle(.white)
        }
    }
}
