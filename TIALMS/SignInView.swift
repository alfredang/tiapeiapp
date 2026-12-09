import SwiftUI

/// Sign-in with a 6-digit code sent to the user's email (the same as the web portal).
struct SignInView: View {
    @EnvironmentObject private var session: Session
    @Environment(\.openURL) private var openURL

    @State private var email = ""
    @State private var code = ""
    @State private var codeSent = false
    @State private var busy = false
    @State private var error: String?
    @State private var notice: String?
    @FocusState private var focus: Field?

    private enum Field { case email, code }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.navyTop, Theme.navyBottom], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 6) {
                        Text("TIA").font(.system(size: 56, weight: .heavy)).foregroundStyle(.white)
                        Text("P E I   L M S").font(.title3.weight(.bold)).kerning(4).foregroundStyle(.white.opacity(0.9))
                        Text(Site.academy).font(.subheadline).foregroundStyle(.white.opacity(0.75)).padding(.top, 6)
                    }
                    .padding(.top, 56)
                    .accessibilityElement(children: .combine)

                    VStack(alignment: .leading, spacing: 14) {
                        Text(codeSent ? "Enter your code" : "Sign in").font(.title2.weight(.bold)).foregroundStyle(Theme.ink)
                        Text(codeSent ? "We sent a 6-digit code to \(email). It is valid for 10 minutes."
                                      : "For students and teachers. Enter the email your academy account uses and we will send you a sign-in code.")
                            .font(.subheadline).foregroundStyle(Theme.muted)

                        if codeSent {
                            TextField("6-digit code", text: $code)
                                .keyboardType(.numberPad)
                                .textContentType(.oneTimeCode)
                                .font(.title2.monospacedDigit().weight(.semibold))
                                .multilineTextAlignment(.center)
                                .focused($focus, equals: .code)
                                .fieldStyle()
                                .onChange(of: code) { _, value in
                                    let digits = String(value.filter(\.isNumber).prefix(6))
                                    if digits != value { code = digits }
                                    if digits.count == 6, !busy { Task { await verify() } }
                                }
                        } else {
                            TextField("Email address", text: $email)
                                .keyboardType(.emailAddress)
                                .textContentType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .submitLabel(.go)
                                .focused($focus, equals: .email)
                                .onSubmit { Task { await sendCode() } }
                                .fieldStyle()
                        }

                        if let error {
                            Label(error, systemImage: "exclamationmark.circle.fill").font(.footnote).foregroundStyle(Theme.bad)
                        } else if let notice {
                            Label(notice, systemImage: "checkmark.circle.fill").font(.footnote).foregroundStyle(Theme.ok)
                        }

                        Button {
                            Task { codeSent ? await verify() : await sendCode() }
                        } label: {
                            if busy { ProgressView().tint(.white) } else { Text(codeSent ? "Sign in" : "Email me a code") }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(busy || (codeSent ? code.count != 6 : !validEmail))

                        if codeSent {
                            HStack {
                                Button("Use another email") { codeSent = false; code = ""; error = nil; notice = nil; focus = .email }
                                Spacer()
                                Button("Send again") { Task { await sendCode(resend: true) } }.disabled(busy)
                            }
                            .font(.footnote.weight(.semibold))
                        }
                    }
                    .padding(20)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(.horizontal, 20)

                    VStack(spacing: 8) {
                        Text("Accounts are created by the academy when you enrol.")
                        Button("Find out about our courses") { openURL(Site.baseURL) }.fontWeight(.semibold)
                    }
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.85))
                    .tint(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                }
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var cleanEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    private var validEmail: Bool { cleanEmail.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil }

    private func sendCode(resend: Bool = false) async {
        guard validEmail, !busy else { return }
        busy = true; error = nil; notice = nil
        defer { busy = false }
        do {
            let _: OkReply = try await API.shared.post("auth/send-code", body: ["email": cleanEmail])
            email = cleanEmail
            codeSent = true
            code = ""
            if resend { notice = "A new code is on its way." }
            focus = .code
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func verify() async {
        guard code.count == 6, !busy else { return }
        busy = true; error = nil; notice = nil
        defer { busy = false }
        do {
            let reply: AuthReply = try await API.shared.post("auth/verify", body: ["email": cleanEmail, "code": code])
            try session.signedIn(reply)
        } catch {
            self.error = error.localizedDescription
            code = ""
        }
    }
}

private extension View {
    func fieldStyle() -> some View {
        self.padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(Theme.page, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line))
            .foregroundStyle(Theme.ink)
    }
}
