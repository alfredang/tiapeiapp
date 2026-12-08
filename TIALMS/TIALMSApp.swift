import SwiftUI

@main
struct TIALMSApp: App {
    @StateObject private var session = Session()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
                .tint(Theme.action)
        }
    }
}

/// Who is signed in and which view (student or teacher) they are using.
@MainActor
final class Session: ObservableObject {
    @Published var user: User?
    @Published var role: String = "student"
    @Published var checking = true
    /// Bumped when the view changes, so screens reload.
    @Published var epoch = 0

    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(forName: .sessionExpired, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.signOut() }
        }
        #if DEBUG
        // Simulator checks and store screenshots: TIA_TOKEN signs in without the email code.
        if let token = DebugHooks.value("TIA_TOKEN") {
            try? Keychain.save(token)
            if let role = DebugHooks.value("TIA_ROLE") { UserDefaults.standard.set(role, forKey: "role") }
        } else if DebugHooks.value("TIA_SIGNED_OUT") != nil {
            Keychain.clear()
        }
        #endif
        Task { await restore() }
    }

    func restore() async {
        defer { checking = false }
        guard API.shared.token != nil else { return }
        if let saved = UserDefaults.standard.string(forKey: "role") { API.shared.role = saved }
        do {
            let reply: MeReply = try await API.shared.get("me")
            adopt(reply.user)
        } catch let error as APIError where error.status == 401 || error.status == 403 {
            signOut()
        } catch {
            // Offline: keep the token and show the app; screens offer "Try again".
            if let data = UserDefaults.standard.data(forKey: "user"), let saved = try? JSONDecoder().decode(User.self, from: data) {
                adopt(saved)
            }
        }
    }

    func signedIn(_ reply: AuthReply) throws {
        try Keychain.save(reply.token)
        adopt(reply.user)
    }

    private func adopt(_ user: User) {
        self.user = user
        let saved = UserDefaults.standard.string(forKey: "role")
        let options = user.appRoles
        role = options.contains(saved ?? "") ? saved! : (options.contains(user.activeRole ?? "") ? user.activeRole! : (options.first ?? "student"))
        API.shared.role = role
        UserDefaults.standard.set(role, forKey: "role")
        if let data = try? JSONEncoder().encode(user) { UserDefaults.standard.set(data, forKey: "user") }
    }

    func switchRole(_ next: String) {
        guard next != role, user?.appRoles.contains(next) == true else { return }
        role = next
        API.shared.role = next
        UserDefaults.standard.set(next, forKey: "role")
        epoch += 1
    }

    func signOut() {
        Keychain.clear()
        UserDefaults.standard.removeObject(forKey: "user")
        UserDefaults.standard.removeObject(forKey: "role")
        API.shared.role = nil
        user = nil
    }
}

struct RootView: View {
    @EnvironmentObject private var session: Session

    var body: some View {
        Group {
            if session.checking {
                ZStack {
                    LinearGradient(colors: [Theme.navyTop, Theme.navyBottom], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                    ProgressView().tint(.white)
                }
            } else if session.user == nil {
                SignInView()
            } else {
                MainTabs().id(session.epoch)
            }
        }
        .animation(.default, value: session.user == nil)
    }
}

struct MainTabs: View {
    @EnvironmentObject private var session: Session
    @State private var tab = DebugHooks.value("TIA_TAB") ?? "home"
    @State private var homePath: [Int] = DebugHooks.value("TIA_CLASS").flatMap { Int($0) }.map { [$0] } ?? []

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack(path: $homePath) { HomeView() }
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag("home")
            NavigationStack { CalendarView() }
                .tabItem { Label("Calendar", systemImage: "calendar") }
                .tag("calendar")
            if session.role == "student" {
                NavigationStack { CertificatesView() }
                    .tabItem { Label("Certificates", systemImage: "rosette") }
                    .tag("certificates")
            }
            NavigationStack { AccountView() }
                .tabItem { Label("Account", systemImage: "person.crop.circle") }
                .tag("account")
        }
    }
}

/// Launch-environment values read only in debug builds (simulator checks, store screenshots).
enum DebugHooks {
    static func value(_ key: String) -> String? {
        #if DEBUG
        return ProcessInfo.processInfo.environment[key].flatMap { $0.isEmpty ? nil : $0 }
        #else
        return nil
        #endif
    }
}
