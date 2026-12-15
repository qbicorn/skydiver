import SkydiverClient
import SkydiverCore
import SwiftUI

/// Two steps, then Skydiver is running:
///   1. Allow: microphone, screen and accessibility on one screen.
///   2. Start: pick a brain (ChatGPT plan, a key, or the Demo), plug in
///      Tarfase memory (found by itself after `tarfase connect`), read what
///      leaves the Mac, and start.
/// 760 x 540, hidden title bar.
struct OnboardingView: View {
    enum Page: Int, CaseIterable { case allow, start }

    @ObservedObject var state: AppState
    @ObservedObject var memory: MemoryModel
    @StateObject var perms = PermissionsModel()
    @StateObject var mic = MicrophonePermission()
    @State var page: Page = .allow
    @State var keyDraft = KeychainDraft()
    @State var apps: [String] = []
    var finish: () -> Void = {}

    /// `page` sets the first page, so the screenshot mode (`--shot onboarding*`)
    /// can open either step.
    init(state: AppState, page: Page = .allow, finish: @escaping () -> Void = {}) {
        self.state = state
        self.memory = state.memory
        _page = State(initialValue: page)
        self.finish = finish
    }

    var body: some View {
        HStack(spacing: 0) {
            side.frame(width: 268)
            VStack(alignment: .leading, spacing: 0) {
                switch page {
                case .allow: allow
                case .start: start
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 34)
            .padding(.top, 40)
            .padding(.bottom, 26)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 760, height: 540)
        .background(P.surface)
        .ignoresSafeArea()
        .animation(Theme.Motion.soft, value: page)
        .onAppear {
            perms.poll()
            if memory.status == .unchecked { state.refreshMemory() }
            if state.chatgptSignIn == .unchecked { state.checkChatGPTPlan() }
        }
        .onDisappear { perms.stopPolling() }
        // Back from System Settings: pick up switches turned on there.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            mic.refresh()
            perms.refresh()
            if page == .start { state.refreshMemory() }
        }
    }

    // MARK: - Side panel

    var side: some View {
        ZStack(alignment: .topLeading) {
            Theme.Gradient.altitude
            Theme.Gradient.horizon.opacity(0.9)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 9) {
                    DropMark(size: 30)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Skydiver").font(T.sized(17, .semibold)).foregroundStyle(Color(hex: 0xFBF9EC))
                        Text("by Tarfase").font(T.monoSized(10)).foregroundStyle(Color(hex: 0xFBF9EC).opacity(0.5))
                    }
                }
                .padding(.bottom, 30)
                Text("You speak.\nIt clicks.\nIt remembers.")
                    .font(T.sized(25, .semibold)).tracking(-0.5).lineSpacing(1)
                    .foregroundStyle(Color(hex: 0xFBF9EC))
                    .padding(.bottom, 26)
                stepRow(1, "Allow", "Mic, screen, accessibility", .allow)
                stepRow(2, "Start", "Brain, memory, go", .start)
                Spacer()
                HStack(alignment: .bottom) {
                    BuddyView(state: page == .allow ? .listening : .working, micLevel: 0.45).scaleEffect(1.9)
                        .frame(width: 60, height: 60)
                    Spacer()
                    Text("Open source · MIT").font(T.monoSized(9.5)).foregroundStyle(Color(hex: 0xFBF9EC).opacity(0.45))
                }
            }
            .padding(.horizontal, 26)
            .padding(.top, 44)
            .padding(.bottom, 22)
        }
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Skydiver setup, step \(page.rawValue + 1) of 2")
    }

    func stepRow(_ n: Int, _ title: String, _ sub: String, _ p: Page) -> some View {
        let on = page == p, done = page.rawValue > p.rawValue
        return HStack(spacing: 10) {
            ZStack {
                Circle().fill(on || done ? Color(hex: 0xC3F53C) : Color.white.opacity(0.08))
                Circle().stroke(Color.white.opacity(on || done ? 0 : 0.18), lineWidth: 1)
                if done {
                    Image(systemName: "checkmark").font(.system(size: 9, weight: .heavy)).foregroundStyle(Color(hex: 0x0A0A0A))
                } else {
                    Text("\(n)").font(T.monoSized(10.5, .semibold)).foregroundStyle(on ? Color(hex: 0x0A0A0A) : Color.white.opacity(0.6))
                }
            }
            .frame(width: 20, height: 20)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(T.sized(13, .semibold)).foregroundStyle(Color(hex: 0xFBF9EC).opacity(on ? 1 : 0.6))
                Text(sub).font(T.sized(11)).foregroundStyle(Color(hex: 0xFBF9EC).opacity(0.45))
            }
        }
        .padding(.vertical, 6)
    }

    // MARK: - Step 1: Allow

    var allGranted: Bool { mic.status == .authorized && perms.screen && perms.accessibility }

    @ViewBuilder var allow: some View {
        eyebrow("Step 1 of 2")
        Text("Three switches, one screen").font(T.display).tracking(-0.4).foregroundStyle(P.ink).padding(.bottom, 6)
        Text("macOS asks for each once. Skydiver uses them only while it runs, and stops the moment you touch the mouse or keyboard.")
            .font(T.body).foregroundStyle(P.ink2).fixedSize(horizontal: false, vertical: true).padding(.bottom, 18)
        VStack(spacing: 8) {
            permissionRow(symbol: "mic.fill", title: "Microphone", line: "Hears you while you hold \(Skydiver.talkShortcut).",
                          granted: mic.status == .authorized,
                          blocked: mic.status == .denied || mic.status == .restricted,
                          action: { Task { await mic.resolve { PermissionsModel.open("Privacy_Microphone") } } },
                          label: mic.status == .notDetermined ? "Allow" : "Open Settings")
            permissionRow(symbol: "rectangle.dashed", title: "Screen Recording", line: "See what you see, so it knows where to click.",
                          granted: perms.screen, blocked: false,
                          action: { PermissionsModel.open("Privacy_ScreenCapture") }, label: "Allow")
            permissionRow(symbol: "cursorarrow.click.2", title: "Accessibility", line: "Press buttons and type for you, in any app.",
                          granted: perms.accessibility, blocked: false,
                          action: { PermissionsModel.open("Privacy_Accessibility") }, label: "Allow")
        }
        .padding(.bottom, 18)
        HStack(spacing: 12) {
            if allGranted {
                Button("Continue") { page = .start }.buttonStyle(AccentButton())
            } else {
                Button("Continue") { page = .start }.buttonStyle(PrimaryButton())
                Text("You can allow the rest later in Settings.").font(T.caption).foregroundStyle(P.ink3)
            }
        }
        .padding(.bottom, 16)
        HStack(spacing: 6) {
            Image(systemName: "info.circle").font(.system(size: 10.5)).foregroundStyle(P.ink3)
            Text("Turned a switch on in System Settings? It ticks here by itself.").font(T.caption).foregroundStyle(P.ink3)
        }
    }

    func permissionRow(symbol: String, title: String, line: String, granted: Bool, blocked: Bool,
                       action: @escaping () -> Void, label: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(granted ? P.canopySoft : P.surfaceRaised)
                Image(systemName: symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(granted ? P.canopy : P.ink2)
            }
            .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(T.headline).foregroundStyle(P.ink)
                Text(blocked ? "Turned off. Switch Skydiver on in Privacy & Security." : line)
                    .font(T.callout).foregroundStyle(blocked ? P.hold : P.ink2).lineLimit(1)
            }
            Spacer(minLength: 8)
            if granted {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 12)).foregroundStyle(P.landed)
                    Text("Allowed").font(T.label).foregroundStyle(P.ink2)
                }
            } else {
                Button(label, action: action).buttonStyle(SecondaryButton()).disabled(mic.requesting)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(P.surfaceSunken))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).stroke(granted ? P.canopy.opacity(0.3) : P.hairline, lineWidth: granted ? 1 : 0.5))
        .accessibilityElement(children: .combine)
        .accessibilityValue(granted ? "allowed" : "not allowed")
    }

    // MARK: - Step 2: Start

    enum Brain: String, CaseIterable { case plan, key, demo }

    var brain: Brain {
        if state.useChatGPTPlan { return .plan }
        if BrainLaunch.provider(named: state.provider).scripted { return .demo }
        return .key
    }

    var chosen: BrainLaunch.Provider { BrainLaunch.provider(named: state.provider) }
    var hasKey: Bool { chosen.keyAccount.map { KeychainStore.has(account: $0) } ?? true }
    static let keyProviders = BrainLaunch.providers.filter { !$0.scripted && $0.vendor != "chatgpt" }

    func pick(_ b: Brain) {
        keyDraft = KeychainDraft()
        switch b {
        case .plan: state.setUseChatGPTPlan(true)
        case .demo:
            if state.useChatGPTPlan { state.setUseChatGPTPlan(false) }
            state.provider = "Demo"
            state.model = "demo"
        case .key:
            if state.useChatGPTPlan { state.setUseChatGPTPlan(false) }
            if BrainLaunch.provider(named: state.provider).scripted || state.useChatGPTPlan {
                state.provider = "OpenAI"
                state.model = BrainLaunch.provider(named: "OpenAI").defaultModel
            }
        }
    }

    @ViewBuilder var start: some View {
        eyebrow("Step 2 of 2")
        Text("Pick a brain, plug in memory").font(T.display).tracking(-0.4).foregroundStyle(P.ink).padding(.bottom, 16)

        SectionHeader(text: "Brain").padding(.bottom, 6)
        HStack(spacing: 8) {
            brainCard(.plan, "ChatGPT plan", state.chatgptSignIn.usable ? "No API key" : "Needs codex login",
                      enabled: state.chatgptSignIn.usable || brain == .plan)
            brainCard(.key, "API key", "OpenAI, Claude, Gemini or local", enabled: true)
            brainCard(.demo, "Demo", "No key · dry run only", enabled: true)
        }
        .padding(.bottom, 8)
        brainDetail.frame(height: 30, alignment: .leading).padding(.bottom, 14)

        SectionHeader(text: "Tarfase memory").padding(.bottom, 6)
        memoryRow.padding(.bottom, 14)

        SectionHeader(text: "What leaves this Mac").padding(.bottom, 6)
        Text(state.disclosureText + (state.captureMode == .app ? "" : " " + Disclosure.privateModeHint))
            .font(T.callout).foregroundStyle(P.ink2).fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled).padding(.bottom, 6)
        if state.captureMode == .app {
            HStack(spacing: 8) {
                Text("App to share").font(T.callout).foregroundStyle(P.ink2)
                Picker("", selection: $state.privateApp) {
                    Text("Pick an app").tag("")
                    ForEach(apps, id: \.self) { Text($0).tag($0) }
                }
                .labelsHidden().frame(width: 200)
            }
            .padding(.bottom, 4)
        }
        Spacer(minLength: 10)
        HStack(spacing: 12) {
            Button("Start Skydiver") {
                state.acceptDisclosure()
                state.onboarded = true
                finish()
            }
            .buttonStyle(AccentButton())
            .disabled((state.captureMode == .app && state.sharedApp == nil) || (brain == .key && !hasKey))
            Button(state.captureMode == .screen ? "Private mode" : "Whole screen") {
                state.captureMode = state.captureMode == .screen ? .app : .screen
            }
            .buttonStyle(LinkButton())
            Button("Back") { page = .allow }.buttonStyle(LinkButton())
            Spacer()
            HStack(spacing: 4) {
                Text("Talk:").font(T.caption).foregroundStyle(P.ink3)
                Keycap(text: Skydiver.talkShortcut)
            }
        }
        .onAppear { apps = SettingsView.appChoices(state.privateApp) }
    }

    func brainCard(_ b: Brain, _ title: String, _ sub: String, enabled: Bool) -> some View {
        let on = brain == b
        return Button { pick(b) } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(title).font(T.headline).foregroundStyle(P.ink)
                    Spacer(minLength: 0)
                    Circle().stroke(on ? P.canopy : P.hairlineStrong, lineWidth: on ? 4.5 : 1).frame(width: 12, height: 12)
                }
                Text(sub).font(T.caption).foregroundStyle(P.ink2).lineLimit(2).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 66, maxHeight: 66, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(on ? P.canopySoft : P.surfaceSunken))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).stroke(on ? P.canopy.opacity(0.7) : P.hairline, lineWidth: on ? 1.2 : 0.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.5)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    @ViewBuilder var brainDetail: some View {
        switch brain {
        case .plan:
            HStack(spacing: 6) {
                Image(systemName: state.chatgptSignIn.usable ? "checkmark.circle.fill" : "info.circle")
                    .foregroundStyle(state.chatgptSignIn.usable ? P.landed : P.ink3).font(.system(size: 11))
                Text(state.chatgptSignIn.summary).font(T.callout).foregroundStyle(P.ink2).lineLimit(1)
                Button("Check again") { state.checkChatGPTPlan() }.buttonStyle(LinkButton())
            }
        case .demo:
            Text("A scripted model for a first look: it plans and clicks nothing. Switch any time in Settings.")
                .font(T.callout).foregroundStyle(P.ink2).lineLimit(2)
        case .key:
            HStack(spacing: 8) {
                Picker("", selection: Binding(get: { chosen.name }, set: { name in
                    state.provider = name
                    state.model = BrainLaunch.provider(named: name).defaultModel
                    keyDraft = KeychainDraft()
                })) {
                    ForEach(Self.keyProviders, id: \.name) { Text($0.name).tag($0.name) }
                }
                .labelsHidden().frame(width: 120)
                .accessibilityLabel("Provider")
                if let account = chosen.keyAccount {
                    if hasKey && !keyDraft.replacing {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(P.landed).font(.system(size: 12))
                        Text("Key saved in Keychain").font(T.callout).foregroundStyle(P.ink2)
                        Button("Replace") { keyDraft.beginReplacement() }.buttonStyle(LinkButton())
                    } else {
                        SecureField("Paste your \(chosen.name) key", text: $keyDraft.value)
                            .textFieldStyle(.plain).font(T.mono)
                            .padding(.horizontal, 8).frame(height: 26)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.field).fill(P.surfaceSunken))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.field).stroke(P.hairlineStrong, lineWidth: 0.5))
                            .onSubmit { saveKey(account) }
                            .accessibilityLabel("\(chosen.name) key")
                        Button("Save") { saveKey(account) }.buttonStyle(SecondaryButton()).disabled(!keyDraft.canSave)
                    }
                } else {
                    Text(chosen.keyHint).font(T.callout).foregroundStyle(P.ink2).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            if keyDraft.saveFailed {
                Text("Could not save to Keychain. Try again.").font(T.caption).foregroundStyle(P.cutaway)
            }
        }
    }

    func saveKey(_ account: String) {
        if keyDraft.save(using: { KeychainStore.save($0, account: account) }) {
            state.brainSettingsChanged()
        }
    }

    var memoryRow: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(memory.connected ? P.canopySoft : P.surfaceRaised)
                Image(systemName: "brain.head.profile").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(memory.connected ? P.canopy : P.ink2)
            }
            .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(memory.connected ? "Connected · \(memory.headline.lowercased())" : "Ask out loud what your team decided")
                    .font(T.headline).foregroundStyle(P.ink).lineLimit(1)
                Text(memory.connected ? "Key found: \(memory.source)"
                     : memory.status == .checking || memory.status == .unchecked ? "Looking for the key tarfase connect saved"
                     : "\u{201C}What did we decide about auth?\u{201D} Connect with tarfase connect.")
                    .font(T.callout).foregroundStyle(P.ink2).lineLimit(1)
            }
            Spacer(minLength: 8)
            if memory.status == .checking || memory.status == .unchecked {
                ProgressView().controlSize(.small)
            } else if !memory.connected && state.memoryMode != "off" {
                Button(memory.cliInstalled ? "Connect" : "Set up") { memory.connectWithCLI() }.buttonStyle(SecondaryButton())
            }
            Toggle("", isOn: Binding(get: { state.memoryMode != "off" }, set: { state.memoryMode = $0 ? "auto" : "off" }))
                .toggleStyle(CanopySwitch()).labelsHidden().frame(width: 36)
                .accessibilityLabel("Tarfase memory")
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(P.surfaceSunken))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).stroke(memory.connected ? P.canopy.opacity(0.3) : P.hairline, lineWidth: memory.connected ? 1 : 0.5))
    }

    func eyebrow(_ text: String) -> some View {
        Text(text.uppercased()).font(T.monoSized(10.5, .semibold)).tracking(1).foregroundStyle(P.canopy).padding(.bottom, 8)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

struct CornerBrackets: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let l: CGFloat = 16
        for (c, dx, dy) in [(CGPoint(x: r.minX, y: r.minY), 1.0, 1.0), (CGPoint(x: r.maxX, y: r.minY), -1.0, 1.0),
                            (CGPoint(x: r.minX, y: r.maxY), 1.0, -1.0), (CGPoint(x: r.maxX, y: r.maxY), -1.0, -1.0)]
        {
            p.move(to: CGPoint(x: c.x + l * dx, y: c.y))
            p.addLine(to: c)
            p.addLine(to: CGPoint(x: c.x, y: c.y + l * dy))
        }
        return p
    }
}
