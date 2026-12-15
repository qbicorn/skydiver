import SkydiverClient
import SkydiverCore
import SwiftUI

/// The Memory tab: is Tarfase connected, what the team decided, what you
/// asked Skydiver to remember, and the sentences that use it by voice.
struct MemoryView: View {
    @ObservedObject var state: AppState
    @ObservedObject var memory: MemoryModel
    @State private var pasting = false
    @State private var pasted = ""
    @State private var pasteError: String?

    init(state: AppState) {
        self.state = state
        self.memory = state.memory
    }

    static let examples = [
        "What did we decide about auth?",
        "What are our decisions?",
        "Remember that staging is on Fly",
        "What do you remember?",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            statusCard
            if !memory.connected && memory.status != .off && memory.status != .checking && memory.status != .unchecked {
                connectCard
            }
            voice
            if !memory.decisions.isEmpty { decisions }
            if !memory.notes.isEmpty { notes }
            privacy
        }
        .onAppear { if memory.status == .unchecked { state.refreshMemory() } }
    }

    var dot: Color {
        switch memory.status {
        case .ready, .empty: return P.landed
        case .checking, .unchecked: return P.hold
        case .off, .notConnected: return P.ink3
        case .error, .noBrain: return P.cutaway
        }
    }

    var statusCard: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(P.canopySoft)
                Image(systemName: "brain.head.profile").font(.system(size: 14, weight: .semibold)).foregroundStyle(P.canopy)
            }
            .frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("Tarfase memory").font(T.headline).foregroundStyle(P.ink)
                    Circle().fill(dot).frame(width: 6, height: 6)
                    Text(memory.headline).font(T.caption).foregroundStyle(P.ink2).lineLimit(1)
                }
                Text(memory.detail).font(T.callout).foregroundStyle(P.ink2)
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            }
            Spacer(minLength: 0)
            Button {
                state.refreshMemory()
            } label: {
                if memory.status == .checking {
                    ProgressView().controlSize(.mini).frame(width: 14, height: 14)
                } else {
                    Image(systemName: "arrow.clockwise").font(.system(size: 11, weight: .semibold)).foregroundStyle(P.ink2)
                }
            }
            .buttonStyle(.plain)
            .frame(width: 22, height: 22)
            .help("Check again")
            .accessibilityLabel("Check Tarfase memory again")
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(P.surfaceSunken))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).stroke(P.hairline, lineWidth: 0.5))
        .accessibilityElement(children: .combine)
    }

    var connectCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Give Skydiver your team\u{2019}s memory").font(T.headline).foregroundStyle(P.ink)
            Text(memory.cliInstalled
                 ? "Run tarfase connect once. Skydiver reuses the key it saves for Claude Code, Cursor or Codex: nothing to paste."
                 : "Install the Tarfase CLI and connect in one Terminal window. Skydiver finds the key by itself.")
                .font(T.callout).foregroundStyle(P.ink2).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button(memory.cliInstalled ? "Run tarfase connect" : "Connect Tarfase") { memory.connectWithCLI() }
                    .buttonStyle(AccentButton())
                Button("Use a key") { pasting.toggle() }.buttonStyle(SecondaryButton())
                Spacer(minLength: 0)
                Link("tarfase.com", destination: URL(string: "https://tarfase.com")!).font(T.callout).foregroundStyle(P.ink2)
            }
            if pasting {
                HStack(spacing: 6) {
                    SecureField("tfk_…", text: $pasted)
                        .textFieldStyle(.plain).font(T.mono)
                        .padding(.horizontal, 8).frame(height: 28)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.field).fill(P.surfaceSunken))
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.field).stroke(P.hairlineStrong, lineWidth: 0.5))
                        .onSubmit(savePasted)
                    Button("Save", action: savePasted).buttonStyle(PrimaryButton()).disabled(pasted.isEmpty)
                }
                Text(pasteError ?? "Saved in your Keychain. Use this when no Claude Code, Cursor or Codex is on this Mac.")
                    .font(T.caption).foregroundStyle(pasteError == nil ? P.ink3 : P.cutaway)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(P.surfaceRaised))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).stroke(P.canopy.opacity(0.35), lineWidth: 1))
    }

    func savePasted() {
        let k = pasted.trimmingCharacters(in: .whitespacesAndNewlines)
        guard k.hasPrefix("tfk_"), k.count >= 12, !k.contains(" ") else {
            pasteError = "That does not look like a Tarfase key (it starts with tfk_)."
            return
        }
        guard KeychainStore.save(k, account: BrainLaunch.tarfaseKeyAccount) else {
            pasteError = "Could not save the key in the Keychain."
            return
        }
        pasted = ""
        pasteError = nil
        pasting = false
        state.refreshMemory()
        state.brainSettingsChanged()
    }

    var voice: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(text: "SAY IT", trailing: AnyView(HStack(spacing: 4) {
                Text("Hold").font(T.caption).foregroundStyle(P.ink3)
                Keycap(text: Skydiver.talkShortcut)
            }))
            FlowRows(items: Self.examples) { text in
                Button { state.ask(text) } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "waveform").font(.system(size: 9, weight: .bold)).foregroundStyle(P.canopy)
                        Text(text).font(T.callout).foregroundStyle(P.ink)
                    }
                    .padding(.horizontal, 9).frame(height: 24)
                    .background(Capsule().fill(P.surfaceSunken))
                    .overlay(Capsule().stroke(P.hairlineStrong, lineWidth: 0.5))
                }
                .buttonStyle(.plain)
                .help("Ask this now (answered from memory, no model call)")
            }
        }
    }

    var decisions: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(text: "TEAM DECISIONS")
            ForEach(memory.decisions.prefix(6)) { d in
                HStack(alignment: .top, spacing: 8) {
                    Text(d.team ? "TEAM" : "MINE").font(T.monoSized(9, .semibold))
                        .foregroundStyle(d.team ? P.onCanopy : P.ink2)
                        .padding(.horizontal, 5).frame(height: 16)
                        .background(RoundedRectangle(cornerRadius: 4).fill(d.team ? P.canopy : P.surfaceRaised))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(d.title).font(T.label).foregroundStyle(P.ink).lineLimit(2)
                        if !d.choice.isEmpty {
                            Text(d.choice).font(T.caption).foregroundStyle(P.ink2).lineLimit(2)
                        }
                    }
                    Spacer(minLength: 0)
                    if d.stale {
                        Text("check").font(T.caption).foregroundStyle(P.hold).help("May no longer hold")
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if memory.decisions.count > 6 {
                Text("+\(memory.decisions.count - 6) more on tarfase.com").font(T.caption).foregroundStyle(P.ink3)
            }
        }
    }

    var notes: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(text: "YOUR NOTES · THIS MAC")
            ForEach(Array(memory.notes.suffix(4).reversed().enumerated()), id: \.offset) { _, n in
                HStack(spacing: 6) {
                    Circle().fill(P.ink3).frame(width: 3, height: 3)
                    Text(n).font(T.callout).foregroundStyle(P.ink).lineLimit(1)
                }
            }
        }
    }

    var privacy: some View {
        Text("Tarfase gets no screen, audio or words from Skydiver. It is read for decisions only; notes stay in ~/.skydiver.")
            .font(T.caption).foregroundStyle(P.ink3).fixedSize(horizontal: false, vertical: true)
    }
}

/// Wraps short pills onto as many rows as they need.
struct FlowRows<Content: View>: View {
    let items: [String]
    let content: (String) -> Content
    var body: some View {
        FlowLayout(spacing: 6) { ForEach(items, id: \.self) { content($0) } }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += row + spacing; row = 0 }
            x += size.width + spacing
            row = max(row, size.height)
        }
        return CGSize(width: width, height: y + row)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += row + spacing; row = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            row = max(row, size.height)
        }
    }
}
