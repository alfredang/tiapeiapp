import SwiftUI

/// One class: overview with the module timeline, timetable, notices and courseware.
struct ClassView: View {
    let classId: Int
    @Environment(\.openURL) private var openURL
    @State private var detail: ClassDetail?
    @State private var loading = true
    @State private var error: String?
    @State private var tab = DebugHooks.value("TIA_CLASS_TAB").flatMap { Tab(rawValue: $0) } ?? Tab.overview
    @State private var web: WebLink?

    enum Tab: String, CaseIterable { case overview = "Overview", timetable = "Timetable", notices = "Notices", courseware = "Courseware" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let detail {
                    header(detail)
                    Picker("Section", selection: $tab) {
                        ForEach(Tab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    switch tab {
                    case .overview: overview(detail)
                    case .timetable: timetable(detail)
                    case .notices: notices(detail)
                    case .courseware: courseware(detail)
                    }
                } else {
                    StateView(loading: loading, error: error) { Task { await load() } }
                }
            }
            .padding(16)
        }
        .background(Theme.page)
        .navigationTitle(detail?.class.runCode ?? "Class")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await load() }
        .task { await load() }
        .sheet(item: $web) { SafariView(url: $0.url).ignoresSafeArea() }
    }

    private func load() async {
        error = nil
        do { detail = try await API.shared.get("classes/\(classId)") } catch { self.error = error.localizedDescription }
        loading = false
    }

    @ViewBuilder private func header(_ d: ClassDetail) -> some View {
        let c = d.class
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text(c.title).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                infoRow("calendar", Day.range(c.startDate, c.endDate))
                infoRow("clock", c.schedule ?? "")
                infoRow("mappin.and.ellipse", [c.mode?.capitalized ?? "", c.venue ?? ""].filter { !$0.isEmpty }.joined(separator: " · "))
                ProgressBar(percent: d.progress.percent).padding(.top, 4)
                Text("\(d.progress.percent)% · \(d.progress.heldSessions) of \(d.progress.totalSessions) sessions held")
                    .font(.caption).foregroundStyle(Theme.muted)
                if let link = WebLink(c.meetingUrl) {
                    Button { openURL(link.url) } label: { Label("Join live class", systemImage: "video.fill") }
                        .buttonStyle(PrimaryButtonStyle())
                }
                if let link = WebLink(c.whatsappUrl) {
                    Button { openURL(link.url) } label: { Label("Class WhatsApp group", systemImage: "bubble.left.and.bubble.right.fill") }
                        .buttonStyle(SoftButtonStyle())
                }
            }
        }
    }

    @ViewBuilder private func infoRow(_ icon: String, _ text: String) -> some View {
        if !text.isEmpty {
            Label { Text(text).font(.subheadline).foregroundStyle(Theme.ink) } icon: { Image(systemName: icon).foregroundStyle(Theme.muted) }
        }
    }

    // MARK: Overview (module timeline)

    @ViewBuilder private func overview(_ d: ClassDetail) -> some View {
        let student = d.view == "student"
        SectionTitle("Module timeline")
        if d.progress.modules.isEmpty {
            Card { Text("The timetable has not been set yet.").font(.subheadline).foregroundStyle(Theme.muted) }
        } else {
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(d.progress.modules.enumerated()), id: \.element.id) { index, m in
                        ModuleRow(module: m, student: student, first: index == 0, last: index == d.progress.modules.count - 1)
                    }
                }
                .padding(.vertical, 6)
            }
        }
        if !d.progress.finalExams.isEmpty {
            SectionTitle("Whole-course assessments")
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(d.progress.finalExams) { ExamLine(exam: $0, student: student) }
                }
            }
        }
        if student, d.progress.finalCertificateId != nil {
            Card {
                Label("Final certificate awarded. See the Certificates tab.", systemImage: "rosette")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ok)
            }
        }
    }

    // MARK: Timetable

    @ViewBuilder private func timetable(_ d: ClassDetail) -> some View {
        if d.sessions.isEmpty {
            EmptyNote(icon: "calendar", title: "No sessions yet", text: "Sessions appear here once the timetable is generated.")
        } else {
            let today = Day.today()
            let next = d.sessions.first { $0.date >= today }?.id
            let groups = Dictionary(grouping: d.sessions) { $0.moduleNo ?? 0 }
            ForEach(groups.keys.sorted { ($0 == 0 ? Int.max : $0) < ($1 == 0 ? Int.max : $1) }, id: \.self) { no in
                let title = d.progress.modules.first { $0.no == no && $0.id != 0 }?.title
                SectionTitle(no == 0 ? "Other sessions" : moduleLabel(no, title))
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        ForEach(Array((groups[no] ?? []).enumerated()), id: \.element.id) { index, s in
                            if index > 0 { Divider().overlay(Theme.line) }
                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(s.title?.isEmpty == false ? s.title! : "Session").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                                    Text([Day.long(s.date), Day.times(s.startTime, s.endTime)].filter { !$0.isEmpty }.joined(separator: " · "))
                                        .font(.caption).foregroundStyle(Theme.muted)
                                }
                                Spacer(minLength: 0)
                                if s.id == next { Chip(text: s.date == today ? "Today" : "Next") }
                                else if let (label, color) = attendanceLabel(s.attendance) { Chip(text: label, color: color) }
                                else if d.view == "student", s.date < today { Chip(text: "Unmarked", color: Theme.muted) }
                            }
                            .padding(14)
                            .opacity(s.date < today ? 0.75 : 1)
                        }
                    }
                }
            }
        }
    }

    // MARK: Notices

    @ViewBuilder private func notices(_ d: ClassDetail) -> some View {
        if d.announcements.isEmpty {
            EmptyNote(icon: "megaphone", title: "No notices", text: "Announcements from your teacher and the academy appear here.")
        } else {
            ForEach(d.announcements) { a in
                Card {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(a.title).font(.headline).foregroundStyle(Theme.ink)
                        Text(Day.stamp(a.createdAt)).font(.caption).foregroundStyle(Theme.muted)
                        if let body = a.body, !body.isEmpty { Text(body).font(.subheadline).foregroundStyle(Theme.ink) }
                        if let link = WebLink(a.linkUrl) {
                            Button { web = link } label: { Label("Open link", systemImage: "link") }.font(.subheadline.weight(.semibold))
                        }
                    }
                }
            }
        }
    }

    // MARK: Courseware

    @ViewBuilder private func courseware(_ d: ClassDetail) -> some View {
        if d.materials.isEmpty {
            EmptyNote(icon: "books.vertical", title: "No courseware yet", text: "Slides, guides and other materials for this course appear here.")
        } else {
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(d.materials.enumerated()), id: \.element.id) { index, m in
                        if index > 0 { Divider().overlay(Theme.line) }
                        Button {
                            if let link = WebLink(m.url) { openURL(link.url) }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "doc.text.fill").foregroundStyle(Theme.action)
                                Text(m.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                if m.audience == "teacher" { Chip(text: "Teacher", color: Theme.warn) }
                                Image(systemName: "arrow.up.right").font(.footnote).foregroundStyle(Theme.muted)
                            }
                            .padding(14)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct ModuleRow: View {
    let module: ModuleProgress
    let student: Bool
    let first: Bool
    let last: Bool

    private var color: Color {
        switch module.state {
        case "done": return Theme.ok
        case "current": return Theme.action
        default: return Theme.muted.opacity(0.5)
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Rectangle().fill(first ? Color.clear : Theme.line).frame(width: 2, height: 14)
                ZStack {
                    Circle().fill(module.state == "upcoming" ? Theme.surface : color).frame(width: 26, height: 26)
                    Circle().stroke(color, lineWidth: 2).frame(width: 26, height: 26)
                    if module.state == "done" {
                        Image(systemName: "checkmark").font(.caption2.weight(.bold)).foregroundStyle(.white)
                    } else {
                        Text(module.id == 0 ? "•" : "\(module.no)").font(.caption2.weight(.bold))
                            .foregroundStyle(module.state == "current" ? .white : Theme.muted)
                    }
                }
                Rectangle().fill(last ? Color.clear : Theme.line).frame(width: 2).frame(maxHeight: .infinity)
            }
            .frame(width: 26)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text(module.id == 0 ? "Other sessions" : module.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    Spacer(minLength: 4)
                    if module.state == "current" { Chip(text: "Now") }
                    if module.certificateId != nil { Image(systemName: "rosette").foregroundStyle(Theme.ok).accessibilityLabel("Certificate earned") }
                }
                Text([Day.range(module.start, module.end), "\(module.held)/\(module.total) sessions",
                      student && module.held > 0 ? "attended \(module.attended)" : ""].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(Theme.muted)
                ForEach(module.exams) { ExamLine(exam: $0, student: student) }
            }
            .padding(.top, 12)
            .padding(.bottom, 10)
        }
        .padding(.horizontal, 14)
        .accessibilityElement(children: .combine)
    }
}

private struct ExamLine: View {
    let exam: ExamResult
    let student: Bool
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "checklist").font(.caption).foregroundStyle(Theme.muted)
            Text(exam.title).font(.caption).foregroundStyle(Theme.ink)
            Spacer(minLength: 4)
            if student {
                let (label, color) = resultLabel(exam.result)
                Chip(text: label, color: color)
            }
        }
    }
}
