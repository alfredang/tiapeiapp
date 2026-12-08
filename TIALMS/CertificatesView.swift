import SwiftUI

/// The student's certificates: one per module, plus the final one.
struct CertificatesView: View {
    @State private var items: [Certificate] = []
    @State private var loading = true
    @State private var error: String?
    @State private var opening: Int?
    @State private var openError: String?
    @State private var web: WebLink?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if items.isEmpty && (loading || error != nil) {
                    StateView(loading: loading, error: error) { Task { await load() } }
                } else if items.isEmpty {
                    EmptyNote(icon: "rosette", title: "No certificates yet",
                              text: "A certificate is issued for each module once its sessions are over and you are assessed Competent, and a final certificate when every module is complete.")
                } else {
                    if let openError {
                        Label(openError, systemImage: "exclamationmark.circle.fill").font(.footnote).foregroundStyle(Theme.bad)
                    }
                    ForEach(items) { cert in
                        Button { Task { await open(cert) } } label: {
                            Card {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: cert.type == "final" ? "rosette" : "checkmark.seal.fill")
                                        .font(.title2).foregroundStyle(cert.type == "final" ? Theme.warn : Theme.action)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Chip(text: cert.type == "final" ? "Final certificate" : "Module certificate",
                                             color: cert.type == "final" ? Theme.warn : Theme.action)
                                        Text(cert.title).font(.headline).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                                        if let course = cert.courseTitle, course != cert.title {
                                            Text(course).font(.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.leading)
                                        }
                                        Text("\(cert.certNo) · issued \(Day.stamp(cert.issuedAt))").font(.caption).foregroundStyle(Theme.muted)
                                    }
                                    Spacer(minLength: 0)
                                    if opening == cert.id { ProgressView() } else {
                                        Image(systemName: "arrow.up.right").font(.footnote).foregroundStyle(Theme.muted)
                                    }
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(opening != nil)
                    }
                    Text("Tap a certificate to view it. Use Share, then Print, to save it as a PDF.").font(.caption).foregroundStyle(Theme.muted)
                }
            }
            .padding(16)
        }
        .background(Theme.page)
        .navigationTitle("Certificates")
        .refreshable { await load() }
        .task { await load() }
        .sheet(item: $web) { SafariView(url: $0.url).ignoresSafeArea() }
    }

    private func load() async {
        error = nil
        do {
            let reply: CertificatesReply = try await API.shared.get("certificates")
            items = reply.certificates
        } catch { self.error = error.localizedDescription }
        loading = false
    }

    private func open(_ cert: Certificate) async {
        opening = cert.id; openError = nil
        defer { opening = nil }
        do {
            let reply: LinkReply = try await API.shared.get("certificates/\(cert.id)/link")
            if let link = WebLink(reply.url) { web = link } else { openError = "This certificate cannot be opened just now." }
        } catch { openError = error.localizedDescription }
    }
}
