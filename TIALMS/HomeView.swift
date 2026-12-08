import SwiftUI

/// Home: this week's sessions and the user's classes with their module progress.
struct HomeView: View {
    @EnvironmentObject private var session: Session
    @State private var classes: [ClassSummary] = []
    @State private var week: [CalendarSession] = []
    @State private var loading = true
    @State private var error: String?
    @State private var web: WebLink?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(greeting).font(.subheadline).foregroundStyle(Theme.muted)
                    Text(session.user?.name ?? "").font(.title2.weight(.bold)).foregroundStyle(Theme.ink)
                    Chip(text: session.role == "teacher" ? "Teacher view" : "Student view")
                }

                if classes.isEmpty && (loading || error != nil) {
                    StateView(loading: loading, error: error) { Task { await load() } }
                } else {
                    SectionTitle("This week")
                    if week.isEmpty {
                        Card { Text("No sessions in the next 7 days.").font(.subheadline).foregroundStyle(Theme.muted) }
                    } else {
                        Card(padding: 0) {
                            VStack(spacing: 0) {
                                ForEach(Array(week.enumerated()), id: \.element.id) { index, s in
                                    if index > 0 { Divider().overlay(Theme.line) }
                                    SessionRow(session: s) { web = WebLink(s.meetingUrl) }
                                }
                            }
                        }
                    }

                    SectionTitle(session.role == "teacher" ? "Classes I teach" : "My classes")
                    if classes.isEmpty {
                        EmptyNote(icon: "graduationcap", title: "No classes yet",
                                  text: session.role == "teacher" ? "Classes you are assigned to teach appear here." : "Your class appears here once you are enrolled.")
                    } else {
                        ForEach(classes) { c in
                            NavigationLink(value: c.id) { ClassCard(item: c) }.buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.page)
        .navigationTitle(Site.appName)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Int.self) { ClassView(classId: $0) }
        .refreshable { await load() }
        .task { await load() }
        .sheet(item: $web) { SafariView(url: $0.url).ignoresSafeArea() }
    }

    private var greeting: String {
        var cal = Calendar.current
        cal.timeZone = .current
        switch cal.component(.hour, from: Date()) {
        case 5..<12: return "Good morning"
        case 12..<18: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private func load() async {
        error = nil
        do {
            async let a: ClassesReply = API.shared.get("classes")
            async let b: CalendarReply = API.shared.get("calendar", query: ["from": Day.today(), "to": Day.plus(7)])
            let (classesReply, calendar) = try await (a, b)
            classes = classesReply.classes
            week = calendar.sessions
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

struct SessionRow: View {
    let session: CalendarSession
    var join: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Text(Day.weekday(session.date)).font(.caption2.weight(.bold)).foregroundStyle(Theme.action)
                Text(Day.dayNo(session.date)).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                Text(Day.month(session.date)).font(.caption2).foregroundStyle(Theme.muted)
            }
            .frame(width: 44)
            VStack(alignment: .leading, spacing: 4) {
                Text(session.title?.isEmpty == false ? session.title! : session.classTitle)
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text([Day.times(session.startTime, session.endTime), session.classTitle].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(Theme.muted)
                if let no = session.moduleNo {
                    Chip(text: moduleLabel(no, session.moduleTitle))
                }
            }
            Spacer(minLength: 0)
            if WebLink(session.meetingUrl) != nil, let join, session.date == Day.today() {
                Button("Join", action: join).buttonStyle(.borderedProminent).controlSize(.small)
            }
        }
        .padding(14)
        .accessibilityElement(children: .combine)
    }
}

struct ClassCard: View {
    let item: ClassSummary

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title).font(.headline).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                        Text([item.runCode ?? "", Day.range(item.startDate, item.endDate)].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                }
                ProgressBar(percent: item.percent)
                HStack {
                    Text("\(item.percent)% · \(item.heldSessions) of \(item.totalSessions) sessions")
                    Spacer()
                    if item.modulesTotal > 0 { Text("\(item.modulesDone)/\(item.modulesTotal) modules") }
                }
                .font(.caption).foregroundStyle(Theme.muted)
                if let m = item.currentModule {
                    Chip(text: "Now: " + moduleLabel(m.no, m.title))
                } else if let status = item.status, !status.isEmpty {
                    Chip(text: status.capitalized, color: status == "completed" ? Theme.ok : Theme.muted)
                }
            }
        }
    }
}
