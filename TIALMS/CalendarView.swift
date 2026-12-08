import SwiftUI

/// Upcoming sessions across the user's classes, by day, with the module of each.
struct CalendarView: View {
    @State private var sessions: [CalendarSession] = []
    @State private var loading = true
    @State private var error: String?
    @State private var days = 60
    @State private var web: WebLink?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if sessions.isEmpty && (loading || error != nil) {
                    StateView(loading: loading, error: error) { Task { await load() } }
                } else if sessions.isEmpty {
                    EmptyNote(icon: "calendar", title: "Nothing scheduled", text: "No sessions in the next \(days) days.")
                } else {
                    let groups = Dictionary(grouping: sessions) { String($0.date.prefix(7)) }
                    ForEach(groups.keys.sorted(), id: \.self) { month in
                        SectionTitle(monthTitle(month))
                        Card(padding: 0) {
                            VStack(spacing: 0) {
                                ForEach(Array((groups[month] ?? []).enumerated()), id: \.element.id) { index, s in
                                    if index > 0 { Divider().overlay(Theme.line) }
                                    NavigationLink(value: s.classId) {
                                        SessionRow(session: s) { web = WebLink(s.meetingUrl) }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                if !loading && error == nil && days < 360 {
                    Button("Show later sessions") { days += 90; Task { await load() } }
                        .buttonStyle(SoftButtonStyle())
                }
                Text("Times are Singapore time (SGT).").font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(16)
        }
        .background(Theme.page)
        .navigationTitle("My Calendar")
        .navigationDestination(for: Int.self) { ClassView(classId: $0) }
        .refreshable { await load() }
        .task { await load() }
        .sheet(item: $web) { SafariView(url: $0.url).ignoresSafeArea() }
    }

    private func monthTitle(_ month: String) -> String {
        guard let date = Day.date(month + "-01") else { return month }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_SG")
        f.timeZone = Site.timeZone
        f.dateFormat = "MMMM yyyy"
        return f.string(from: date)
    }

    private func load() async {
        error = nil
        do {
            let reply: CalendarReply = try await API.shared.get("calendar", query: ["from": Day.today(), "to": Day.plus(days)])
            sessions = reply.sessions
        } catch { self.error = error.localizedDescription }
        loading = false
    }
}
