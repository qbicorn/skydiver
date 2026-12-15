import AppKit
import SkydiverClient
import SkydiverCore
import SwiftUI

/// `SkydiverApp --shot NAME [--out file.png] [--theme dark|light]`
/// `SkydiverApp --shot all --dir DIR`
///
/// Renders one screen with sample data straight to a PNG (2x), offscreen.
/// No brain, no microphone, no prompts, and no Screen Recording permission:
/// the app draws its own views into a bitmap, it never captures the screen.
enum Shots {
    static let names = ["hero", "popover", "popover-memory", "onboarding-allow", "onboarding-start",
                        "settings", "history", "buddies"]

    static func run(name: String, argv: [String]) {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let theme = value(after: "--theme", in: argv) ?? "dark"
        app.appearance = NSAppearance(named: theme == "light" ? .aqua : .darkAqua)
        let state = sample()
        var jobs: [(String, String)] = []
        if name == "all" {
            let dir = value(after: "--dir", in: argv) ?? "."
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            jobs = names.map { ($0, "\(dir)/\($0).png") }
        } else {
            jobs = [(name, value(after: "--out", in: argv) ?? "\(name).png")]
        }
        DispatchQueue.main.async {
            for (n, path) in jobs {
                guard let (view, size) = scene(n, state: state) else {
                    print("unknown shot \(n); one of: \(names.joined(separator: ", "))")
                    continue
                }
                do {
                    let scale = Double(value(after: "--scale", in: argv) ?? "") ?? 2
                    try render(view, size: size, to: path, scale: scale)
                    print("wrote \(path)")
                } catch {
                    print("failed \(n): \(error)")
                }
            }
            exit(0)
        }
        app.run()
    }

    static func value(after flag: String, in argv: [String]) -> String? {
        guard let i = argv.firstIndex(of: flag), i + 1 < argv.count else { return nil }
        return argv[i + 1]
    }

    static func card<V: View>(_ v: V, radius: CGFloat = Theme.Radius.popover) -> some View {
        v.background(P.surface)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(P.hairlineStrong, lineWidth: 0.5))
    }

    /// A window as macOS draws it, minus the screen: rounded, hairline, traffic lights.
    /// `titlebar`: room for the title bar the real window draws over its content.
    static func window<V: View>(_ v: V, size: CGSize, titlebar: CGFloat = 0) -> some View {
        let size = CGSize(width: size.width, height: size.height + titlebar)
        return ZStack(alignment: .topLeading) {
            v.frame(width: size.width, height: size.height - titlebar)
                .padding(.top, titlebar)
                .background(P.surface)
            HStack(spacing: 8) {
                ForEach([0xFF5F57, 0xFEBC2E, 0x28C840], id: \.self) { c in
                    Circle().fill(Color(hex: UInt32(c))).frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.black.opacity(0.18), lineWidth: 0.5))
                }
            }
            .padding(.leading, 14).padding(.top, 14)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    static func scene(_ name: String, state: AppState) -> (AnyView, CGSize?)? {
        switch name {
        case "hero":
            return (AnyView(HeroScene(state: state)), CGSize(width: 1600, height: 800))
        case "popover":
            return (AnyView(card(PopoverView(state: state, tab: .ask)).padding(24).background(Backdrop())), nil)
        case "popover-memory":
            return (AnyView(card(PopoverView(state: state, tab: .memory)).padding(24).background(Backdrop())), nil)
        case "onboarding-allow", "onboarding-start":
            let page: OnboardingView.Page = name == "onboarding-allow" ? .allow : .start
            return (AnyView(window(OnboardingView(state: state, page: page), size: CGSize(width: 760, height: 540))
                .padding(24).background(Backdrop())), nil)
        case "settings":
            return (AnyView(window(SettingsView(state: state).background(P.surface), size: CGSize(width: 700, height: 520), titlebar: 30)
                .padding(24).background(Backdrop())), nil)
        case "history":
            return (AnyView(window(HistoryView(state: state).background(P.surface), size: CGSize(width: 780, height: 520), titlebar: 30)
                .padding(24).background(Backdrop())), nil)
        case "buddies":
            return (AnyView(BuddySheetView().padding(28).background(Theme.Gradient.altitude)), nil)
        case "dmg":
            return (AnyView(DMGBackground()), CGSize(width: 660, height: 420))
        default:
            return nil
        }
    }

    /// Draws the view into a 2x bitmap without putting it on screen.
    static func render(_ view: AnyView, size: CGSize?, to path: String, scale: CGFloat = 2) throws {
        let host = NSHostingView(rootView: view.environment(\.colorScheme, NSApp.effectiveAppearance.name == .aqua ? .light : .dark))
        let s = size ?? host.fittingSize
        host.frame = NSRect(origin: .zero, size: s)
        let w = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: s.width, height: s.height),
                         styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))  // fonts, layout and first frames settle
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(s.width * scale), pixelsHigh: Int(s.height * scale),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { throw CocoaError(.fileWriteUnknown) }
        rep.size = s
        host.cacheDisplay(in: host.bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
        try data.write(to: URL(fileURLWithPath: path))
        w.close()
    }

    /// Sample tasks and memory shaped like the design. Never saved to disk.
    static func sample() -> AppState {
        let s = AppState.shared
        s.status = .connected
        s.label = .waiting
        s.chatgptSignIn = .chatgpt
        let now = Date()
        func step(_ id: String, _ line: String, _ text: String, _ st: Step.Status, _ c: [Double], waited: Double? = nil) -> Step {
            var x = Step(id: id, line: line, text: text, status: st)
            if c.count == 6 { (x.see, x.send, x.think, x.act, x.app, x.check) = (c[0], c[1], c[2], c[3], c[4], c[5]) }
            x.waitedMs = waited
            return x
        }
        var current = TaskRecord(id: "9", title: "Add Clerk sign-in to the dashboard", state: "active", started: now.addingTimeInterval(-6), mode: "background")
        current.steps = [
            step("c1", "say \"adding Clerk\"", "Heard \u{201C}add sign-in to the dashboard\u{201D}", .done, [120, 60, 420, 40, 80, 80]),
            step("c2", "press #14", "Opened Authentication", .done, [90, 40, 380, 60, 160, 110]),
            step("c3", "press #22", "Clicked Add provider", .done, [80, 40, 330, 50, 120, 80]),
            step("c4", "press #31", "Pick Clerk", .waiting, []),
            step("c5", "done \"Check the sign-in page\"", "Check the sign-in page", .todo, []),
        ]
        var t1 = TaskRecord(id: "8", title: "Archive the Kitehouse invoice in Mail", state: "done", started: now.addingTimeInterval(-300), ended: now.addingTimeInterval(-293.8), mode: "background",
                            notes: ["Found the Kitehouse invoice from Nov 28 and archived it after the 3 s confirm."])
        t1.steps = [
            step("a1", "press #12", "Searched Mail for Kitehouse", .done, [90, 40, 380, 60, 220, 110]),
            step("a2", "press #31", "Opened the Nov 28 invoice", .done, [80, 40, 320, 50, 160, 90]),
            step("a3", "press #7", "Archived it", .done, [90, 40, 300, 3120, 140, 100], waited: 3000),
            step("a4", "check \"Archived\"", "Confirmed it left the inbox", .done, [60, 30, 260, 0, 0, 70]),
        ]
        var t2 = TaskRecord(id: "7", title: "What did we decide about auth?", state: "done", started: now.addingTimeInterval(-3600), ended: now.addingTimeInterval(-3599.4), mode: "background",
                            notes: ["Your team decided: Use Clerk for authentication."])
        t2.steps = []
        let t3 = TaskRecord(id: "6", title: "Rename the Q4 deck in Finder", state: "done", started: now.addingTimeInterval(-14400), ended: now.addingTimeInterval(-14386), mode: "dry-run")
        let t4 = TaskRecord(id: "5", title: "Book Thursday 3 pm with Sam", state: "stopped", started: now.addingTimeInterval(-90000), ended: now.addingTimeInterval(-89991), mode: "background")
        s.tasks = [current, t1, t2, t3, t4]
        s.lastSaid = "Your team decided: Use Clerk for authentication, because SSO for enterprise customers."
        let m = s.memory
        m.status = .ready
        m.source = "tarfase connect (Claude Code)"
        m.decisions = [
            .init(title: "Use Clerk for authentication", choice: "All new apps sign in with Clerk", rationale: "SSO for enterprise customers", workspace: "web", team: true, stale: false),
            .init(title: "No deploys on Fridays", choice: "Ship Monday to Thursday", rationale: "Weekend on-call is thin", workspace: "platform", team: true, stale: false),
            .init(title: "pnpm, not npm", choice: "One lockfile per repo", rationale: "Faster installs", workspace: "web", team: true, stale: false),
            .init(title: "Postgres on Neon for previews", choice: "Branch per pull request", rationale: "Cheap throwaway databases", workspace: "platform", team: false, stale: true),
        ]
        m.notes = ["staging lives on Fly", "the design review is on Thursdays"]
        m.checkedAt = now
        return s
    }
}

/// The disk image window (660 x 420). Finder draws the app icon at (170, 200)
/// and the Applications link at (490, 200) on top of it (app/scripts/dmg.sh).
struct DMGBackground: View {
    let cream = Color(hex: 0xFBF9EC)
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: 0x0A0A0A)
            GridLines().stroke(Color.white.opacity(0.03), lineWidth: 1)
            RadialGradient(colors: [Color(hex: 0xC3F53C, opacity: 0.16), .clear], center: UnitPoint(x: 0.5, y: 1.1), startRadius: 10, endRadius: 380)
            HStack(spacing: 8) {
                DropMark(size: 20)
                Text("Skydiver").font(T.sized(14, .semibold)).foregroundStyle(cream)
                Text("by Tarfase").font(T.monoSized(10.5)).foregroundStyle(cream.opacity(0.45))
            }
            .offset(x: 24, y: 22)
            // Arrow between the two icons.
            Path { p in
                p.move(to: CGPoint(x: 262, y: 200))
                p.addLine(to: CGPoint(x: 392, y: 200))
            }
            .stroke(Color(hex: 0xC3F53C), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [2, 9]))
            Path { p in
                p.move(to: CGPoint(x: 386, y: 190))
                p.addLine(to: CGPoint(x: 398, y: 200))
                p.addLine(to: CGPoint(x: 386, y: 210))
            }
            .stroke(Color(hex: 0xC3F53C), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            VStack(spacing: 6) {
                Text("Drag Skydiver into Applications").font(T.sized(15, .semibold)).foregroundStyle(cream)
                Text("First open: if macOS stops it, System Settings \u{203A} Privacy & Security \u{203A} Open Anyway.")
                    .font(T.sized(11)).foregroundStyle(cream.opacity(0.5))
            }
            .frame(width: 660).offset(y: 306)
            Text("github.com/qbicorn/skydiver  \u{00B7}  tarfase.com").font(T.monoSized(10)).foregroundStyle(cream.opacity(0.35))
                .frame(width: 660).offset(y: 388)
        }
        .frame(width: 660, height: 420)
    }
}

/// Tarfase dark backdrop with the lime horizon, for screenshots.
struct Backdrop: View {
    var body: some View {
        ZStack {
            Color(hex: 0x0A0A0A)
            RadialGradient(colors: [Color(hex: 0xC3F53C, opacity: 0.16), .clear], center: .bottomTrailing, startRadius: 10, endRadius: 520)
        }
    }
}

/// The README hero, drawn from the app's own views: a mock app, the companion
/// flying with its lime trail and saying what it remembered, and the popover.
struct HeroScene: View {
    @ObservedObject var state: AppState
    let cream = Color(hex: 0xFBF9EC)

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: 0x070707)
            GridLines().stroke(Color.white.opacity(0.035), lineWidth: 1)
            RadialGradient(colors: [Color(hex: 0xC3F53C, opacity: 0.22), .clear], center: UnitPoint(x: 0.82, y: 1.05), startRadius: 20, endRadius: 760)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    DropMark(size: 34)
                    Text("Skydiver").font(T.sized(22, .semibold)).foregroundStyle(cream)
                    Text("by Tarfase").font(T.monoSized(13)).foregroundStyle(cream.opacity(0.45))
                }
                .padding(.bottom, 54)
                Text("OPEN SOURCE · MACOS · MIT").font(T.monoSized(13, .semibold)).tracking(2).foregroundStyle(Color(hex: 0xC3F53C))
                    .padding(.bottom, 18)
                Text("You speak.\nIt clicks.\nIt remembers.")
                    .font(T.sized(78, .semibold)).tracking(-2.4).lineSpacing(-4).foregroundStyle(cream)
                    .padding(.bottom, 26)
                Text("The open-source OpenAI Skydive alternative\nwith team memory. Any model, or your ChatGPT plan.")
                    .font(T.sized(21)).lineSpacing(4).foregroundStyle(cream.opacity(0.62))
                    .padding(.bottom, 34)
                HStack(spacing: 10) {
                    Text("Hold").font(T.sized(15, .medium)).foregroundStyle(cream.opacity(0.55))
                    key("⌃ control")
                    key("space")
                    Text("in any app, and talk").font(T.sized(15, .medium)).foregroundStyle(cream.opacity(0.55))
                }
            }
            .padding(.leading, 96).padding(.top, 92)

            MockApp().frame(width: 560, height: 420).offset(x: 850, y: 170)
            // Ink trail into the button, then the companion and what it said.
            TrailPath().stroke(LinearGradient(colors: [Color(hex: 0xC3F53C, opacity: 0), Color(hex: 0xC3F53C)], startPoint: .leading, endPoint: .trailing),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 1600, height: 800)
            BuddyView(state: .working, time: 1.2).scaleEffect(2.1).offset(x: 1318, y: 448)
            HeroBubble(text: "Your team decided: Clerk for auth. Adding it.").offset(x: 1092, y: 492)
        }
        .frame(width: 1600, height: 800)
        .clipped()
    }

    func key(_ text: String) -> some View {
        Text(text).font(T.monoSized(14, .medium)).foregroundStyle(cream)
            .padding(.horizontal, 10).frame(height: 30)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.white.opacity(0.18), lineWidth: 1))
    }
}

struct HeroBubble: View {
    let text: String
    var body: some View {
        Text(text).font(T.sized(16, .medium)).foregroundStyle(Color(hex: 0x0A0A0A))
            .padding(.horizontal, 16).padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(hex: 0xFBF9EC)))
            .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
            .fixedSize()
    }
}

struct GridLines: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        stride(from: r.minX, through: r.maxX, by: 64).forEach { x in p.move(to: CGPoint(x: x, y: r.minY)); p.addLine(to: CGPoint(x: x, y: r.maxY)) }
        stride(from: r.minY, through: r.maxY, by: 64).forEach { y in p.move(to: CGPoint(x: r.minX, y: y)); p.addLine(to: CGPoint(x: r.maxX, y: y)) }
        return p
    }
}

struct TrailPath: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 930, y: 700))
        p.addCurve(to: CGPoint(x: 1306, y: 438), control1: CGPoint(x: 1080, y: 760), control2: CGPoint(x: 1190, y: 470))
        return p
    }
}

/// A plain light settings page the companion works in (no real product).
struct MockApp: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                ForEach([0xFF5F57, 0xFEBC2E, 0x28C840], id: \.self) { c in Circle().fill(Color(hex: UInt32(c))).frame(width: 11, height: 11) }
                Spacer()
                Text("dashboard / settings / authentication").font(T.monoSized(11)).foregroundStyle(Color(hex: 0x6B6B66))
                Spacer()
            }
            .padding(.horizontal, 14).frame(height: 38)
            .background(Color(hex: 0xF4F3EE))
            Divider()
            VStack(alignment: .leading, spacing: 14) {
                Text("Authentication").font(T.sized(22, .semibold)).foregroundStyle(Color(hex: 0x111111))
                Text("How people sign in to your dashboard.").font(T.sized(13)).foregroundStyle(Color(hex: 0x6B6B66))
                row("Email and password", on: true)
                row("Magic link", on: false)
                HStack {
                    Text("Sign-in providers").font(T.sized(14, .semibold)).foregroundStyle(Color(hex: 0x111111))
                    Spacer()
                    Text("Add provider").font(T.sized(13, .semibold)).foregroundStyle(Color(hex: 0xFBF9EC))
                        .padding(.horizontal, 14).frame(height: 32)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x111111)))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0x9CCB1E), lineWidth: 2.5).padding(-4))
                }
                .padding(.top, 6)
                HStack(spacing: 8) {
                    ForEach(["Google", "GitHub", "Clerk", "SAML"], id: \.self) { n in
                        Text(n).font(T.sized(12, .medium)).foregroundStyle(Color(hex: 0x333330))
                            .padding(.horizontal, 10).frame(height: 26)
                            .background(Capsule().fill(Color(hex: 0xF1F0EA)))
                            .overlay(Capsule().stroke(Color.black.opacity(0.08), lineWidth: 0.5))
                    }
                }
                Spacer()
            }
            .padding(24)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: .black.opacity(0.5), radius: 40, y: 26)
        .environment(\.colorScheme, .light)
    }

    func row(_ title: String, on: Bool) -> some View {
        HStack {
            Text(title).font(T.sized(14)).foregroundStyle(Color(hex: 0x111111))
            Spacer()
            Capsule().fill(on ? Color(hex: 0x111111) : Color(hex: 0xDDDCD6)).frame(width: 34, height: 20)
                .overlay(Circle().fill(.white).frame(width: 16, height: 16).offset(x: on ? 7 : -7))
        }
        .padding(.vertical, 6)
        .overlay(Rectangle().fill(Color.black.opacity(0.06)).frame(height: 1), alignment: .bottom)
    }
}
