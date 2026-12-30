import SwiftUI

struct AuthScreen: View {
    let session: AuthSession
    @State private var address = ""
    @State private var code = ""
    @State private var revealed = false
    @State private var showingKeychainLab = false
    @FocusState private var emailFocused: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AccessibilityFocusState(for: .voiceOver) private var accessibilityFocus: AccessibilityTarget?

    private enum AccessibilityTarget: Hashable { case error, authenticated }

    private var ink: Color { colorScheme == .dark ? Color(red: 0.88, green: 0.91, blue: 0.88) : Color(red: 0.10, green: 0.19, blue: 0.16) }
    private var canvas: Color { colorScheme == .dark ? Color(red: 0.07, green: 0.12, blue: 0.10) : Color(red: 0.96, green: 0.97, blue: 0.93) }
    private var panel: Color { colorScheme == .dark ? Color(red: 0.12, green: 0.18, blue: 0.15) : .white }
    private var mutedInk: Color { colorScheme == .dark ? Color(red: 0.69, green: 0.76, blue: 0.71) : Color(red: 0.31, green: 0.40, blue: 0.34) }
    private var errorInk: Color { colorScheme == .dark ? Color(red: 1, green: 0.72, blue: 0.53) : Color(red: 0.65, green: 0.15, blue: 0.17) }
    private let jade = Color(red: 0.17, green: 0.44, blue: 0.34)
    private var isWorking: Bool { if case .working = session.state { return true }; return false }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                brand
                switch session.state {
                case .authenticated(let profile): authorized(profile)
                case .signedOut(let message): login(message: message)
                case .working: login(message: nil)
                }
                footer
                Button { showingKeychainLab = true } label: {
                    Label("Keychain lab", systemImage: "key")
                }
                .font(.subheadline)
                .frame(minHeight: 44)
                .accessibilityIdentifier("keychainLab")
            }
            .frame(maxWidth: 480, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .sheet(isPresented: $showingKeychainLab) { KeychainDemoView() }
        .scrollDismissesKeyboard(.interactively)
        .background(canvas.ignoresSafeArea())
        .foregroundStyle(ink)
        .onChange(of: session.state) { _, state in
            switch state {
            case .authenticated:
                code = ""; revealed = false; emailFocused = false
                accessibilityFocus = .authenticated
            case .signedOut(let message):
                accessibilityFocus = message == nil ? nil : .error
            case .working:
                accessibilityFocus = nil
            }
        }
    }

    private var brand: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 23, weight: .medium))
                .padding(11).background(jade, in: RoundedRectangle(cornerRadius: 13))
                .foregroundStyle(.white).accessibilityHidden(true)
            Text("authflow").font(.system(.title3, design: .monospaced, weight: .bold))
            Spacer()
            Label("LOCAL DEMO", systemImage: "circle.fill")
                .font(.system(.caption2, design: .monospaced, weight: .semibold))
                .foregroundStyle(mutedInk)
        }
    }

    private func login(message: String?) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Welcome back.").font(.system(.largeTitle, design: .serif, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                Text("Explore a session-safe sign-in flow. No real account or network required.")
                    .font(.subheadline).foregroundStyle(mutedInk)
            }
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    fieldLabel("Demo email")
                    TextField("Demo email", text: $address, prompt: Text("alex@example.test").foregroundStyle(mutedInk))
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .keyboardType(.emailAddress).focused($emailFocused)
                        .accessibilityLabel("Demo email").accessibilityHint("Use an example.test address.")
                        .accessibilityIdentifier("demoEmail")
                        .disabled(isWorking).padding(14).background(canvas, in: RoundedRectangle(cornerRadius: 12))
                }
                VStack(alignment: .leading, spacing: 8) {
                    fieldLabel("Access code")
                    HStack(spacing: 8) {
                        SecureCodeField(code: $code, revealed: revealed, enabled: !isWorking)
                            .disabled(isWorking)
                            .frame(minHeight: 28)
                        Button { revealed.toggle() } label: {
                            Image(systemName: revealed ? "eye.slash" : "eye").frame(minWidth: 44, minHeight: 44)
                        }.buttonStyle(.plain).disabled(isWorking)
                            .accessibilityLabel(revealed ? "Hide demo code" : "Show demo code")
                            .accessibilityHint(revealed ? "Masks the code on screen." : "Reveals the code visually; the accessibility value remains the character count.")
                    }.padding(.leading, 14).padding(.trailing, 4).background(canvas, in: RoundedRectangle(cornerRadius: 12))
                }
                if let message {
                    Label(message, systemImage: "exclamationmark.circle")
                        .font(.subheadline).foregroundStyle(errorInk)
                        .accessibilityLabel("Sign-in error: \(message)")
                        .accessibilityIdentifier("authError")
                        .accessibilityFocused($accessibilityFocus, equals: .error)
                }
                if isWorking {
                    HStack(spacing: 10) {
                        ProgressView().tint(.white).accessibilityHidden(true)
                        Text("Signing in…").font(.headline)
                    }.frame(maxWidth: .infinity).padding(14).foregroundStyle(.white)
                        .background(jade, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Signing in")
                        .accessibilityIdentifier("workingState")
                    Button("Cancel request", action: session.cancel)
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        .accessibilityIdentifier("cancelRequest")
                } else {
                    Button {
                        emailFocused = false
                        session.submit(address: address, code: code)
                    } label: {
                        HStack { Spacer(); Text(message == nil ? "Sign in" : "Retry sign-in").font(.headline); Image(systemName: "arrow.right").accessibilityHidden(true); Spacer() }
                    }.buttonStyle(PrimaryButtonStyle(tint: jade)).accessibilityIdentifier("signIn")
                }
            }.padding(20).background(panel, in: RoundedRectangle(cornerRadius: 22))
            VStack(alignment: .leading, spacing: 10) {
                Label("Try it yourself", systemImage: "sparkle.magnifyingglass").font(.headline)
                Text("Only example.test addresses work. Use a demo identity to explore success, rejection, and cancellation.")
                    .font(.footnote).foregroundStyle(mutedInk)
                let actionLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                    : AnyLayout(HStackLayout(spacing: 10))
                actionLayout {
                    Button { fill(code: "482619") } label: { Text("Fill demo").frame(minHeight: 36) }
                        .buttonStyle(.bordered).tint(jade).accessibilityIdentifier("fillDemo")
                    Button { fill(code: "000000") } label: { Text("Fill rejected").frame(minHeight: 36) }
                        .buttonStyle(.bordered).tint(jade).accessibilityIdentifier("fillRejected")
                }.disabled(isWorking)
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(panel, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    private func authorized(_ profile: DemoProfile) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 48)).foregroundStyle(jade).accessibilityHidden(true)
            Text("You're signed in.").font(.system(.largeTitle, design: .serif, weight: .bold))
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("authenticatedHeading")
                .accessibilityFocused($accessibilityFocus, equals: .authenticated)
            Text("This identity exists only in memory. No token or account was created.")
                .font(.subheadline).foregroundStyle(mutedInk)
            VStack(alignment: .leading, spacing: 8) {
                Label("ACTIVE DEMO SESSION", systemImage: "circle.fill")
                    .font(.system(.caption, design: .monospaced, weight: .semibold)).foregroundStyle(mutedInk)
                Text(profile.address).font(.headline).textSelection(.enabled).accessibilityIdentifier("activeIdentity")
                Divider()
                Text("Single source of truth: authenticated").font(.footnote).foregroundStyle(mutedInk)
            }.padding(20).frame(maxWidth: .infinity, alignment: .leading).background(panel, in: RoundedRectangle(cornerRadius: 20))
            Button {
                address = ""; code = ""; revealed = false
                session.signOut()
            } label: { Label("Sign out", systemImage: "arrow.right.square").frame(maxWidth: .infinity) }
                .buttonStyle(PrimaryButtonStyle(tint: jade)).accessibilityIdentifier("signOut")
        }
    }
    private var footer: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock").accessibilityHidden(true)
            Text("On-device, synthetic authentication. Never enter real credentials.")
        }.font(.footnote).foregroundStyle(mutedInk)
    }
    private func fieldLabel(_ text: String) -> some View { Text(text).font(.subheadline.weight(.semibold)).accessibilityHidden(true) }
    private func fill(code: String) {
        address = "alex@example.test"; self.code = code; revealed = false; emailFocused = false
        session.clearMessage()
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    let tint: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.padding(14).frame(minHeight: 48).foregroundStyle(.white)
            .background(tint.opacity(configuration.isPressed ? 0.76 : 1), in: RoundedRectangle(cornerRadius: 12))
    }
}
