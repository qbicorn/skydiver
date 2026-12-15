import SkydiverClient
import SkydiverCore
import SwiftUI

typealias P = Theme.Palette
typealias T = Theme.Typography

/// The Skydiver mark: the Tarfase tile with the lime companion. Falls back to the
/// Drop when the image is missing (tests, `swift run`).
struct DropMark: View {
    var size: CGFloat = 16
    static let image: NSImage? = Bundle.main.image(forResource: "BrandMark")
    var body: some View {
        Group {
            if let img = Self.image {
                Image(nsImage: img).resizable().interpolation(.high)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            } else {
                DropShape().fill(Theme.Gradient.body(for: .idle))
                    .overlay(DropShape().stroke(Theme.Palette.buddyEdge.opacity(0.9), lineWidth: 1))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct Keycap: View {
    let text: String
    var lit = false
    var body: some View {
        Text(text)
            .font(T.mono)
            .foregroundStyle(P.ink2)
            .padding(.horizontal, 6)
            .frame(height: 20)
            .background(RoundedRectangle(cornerRadius: 5).fill(P.surface))
            .overlay(RoundedRectangle(cornerRadius: 5).stroke(lit ? P.canopy : P.hairlineStrong, lineWidth: lit ? 1.5 : 0.5))
    }
}

/// Dry-run | Background | Drive | Guide, styled like the mock (white selected segment on a sunken track).
struct ModeSegments: View {
    @Binding var mode: InputMode
    var driveAllowed: Bool
    var body: some View {
        HStack(spacing: 2) {
            ForEach(InputMode.allCases, id: \.self) { m in
                let disabled = m == .drive && !driveAllowed
                Button { if !disabled { mode = m } } label: {
                    Text(m.title)
                        .font(T.sized(12, mode == m ? .semibold : .regular))
                        .foregroundStyle(disabled ? P.ink3 : P.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 24)
                        .background {
                            if mode == m {
                                RoundedRectangle(cornerRadius: Theme.Radius.segment).fill(P.surfaceRaised)
                                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.segment).stroke(P.hairlineStrong, lineWidth: 0.5))
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(disabled ? "Turn on Allow Drive mode in Settings first" : m.note)
                .accessibilityLabel(m.title)
                .accessibilityAddTraits(mode == m ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 9).fill(P.surfaceSunken))
        .animation(Theme.Motion.snappy, value: mode)
    }
}

extension InputMode {
    var title: String {
        switch self {
        case .dryRun: return "Dry-run"
        case .background: return "Background"
        case .drive: return "Drive"
        case .guide: return "Guide"
        }
    }
    var note: String {
        switch self {
        case .dryRun: return "Shows what it would do. Nothing is clicked."
        case .background: return "Acts in your apps while you keep working. Your pointer stays put."
        case .drive: return "Uses your real mouse and keyboard. Move to take over."
        case .guide: return "Explains, points and draws. You do the clicking; it never acts."
        }
    }
}

/// 16 pt status glyph for a step or task.
struct StepGlyph: View {
    let status: Step.Status
    var time: Double = 0
    var body: some View {
        ZStack {
            switch status {
            case .done:
                Circle().fill(P.canopySoft)
                Image(systemName: "checkmark").font(.system(size: 7.5, weight: .bold)).foregroundStyle(P.canopy)
            case .active:
                Circle().fill(P.canopySoft)
                Circle().fill(P.canopy).frame(width: 6, height: 6)
                    .opacity(Theme.Motion.reduce ? 1 : 0.5 + 0.5 * cos(time * 4))
            case .waiting:
                Circle().stroke(P.hold, lineWidth: 2).padding(2)
            case .todo:
                Circle().stroke(P.ink3, lineWidth: 1).padding(1.5)
            case .failed:
                Circle().fill(P.cutaway.opacity(0.14))
                Image(systemName: "xmark").font(.system(size: 7, weight: .bold)).foregroundStyle(P.cutaway)
            }
        }
        .frame(width: 16, height: 16)
        .accessibilityHidden(true)
    }
}

/// Tarfase eyebrow: small uppercase mono label.
struct SectionHeader: View {
    let text: String
    var trailing: AnyView? = nil
    var body: some View {
        HStack {
            Text(text.uppercased()).font(T.monoSized(10, .medium)).tracking(0.8).foregroundStyle(P.ink3)
            Spacer()
            trailing
        }
    }
}

/// Tarfase primary action: ink on cream (dark), cream on ink (light).
struct PrimaryButton: ButtonStyle {
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(T.sized(12.5, .semibold))
            .foregroundStyle(P.onAction)
            .padding(.horizontal, 14)
            .frame(height: 30)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.button)
                .fill(configuration.isPressed ? P.actionPressed : P.action))
            .opacity(enabled ? 1 : 0.45)
    }
}

/// Lime accent action, used once per screen for the thing that matters most.
struct AccentButton: ButtonStyle {
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(T.sized(12.5, .semibold))
            .foregroundStyle(P.onCanopy)
            .padding(.horizontal, 14)
            .frame(height: 30)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.button)
                .fill(configuration.isPressed ? P.canopyDeep : P.canopy))
            .opacity(enabled ? 1 : 0.45)
    }
}

struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(T.sized(12.5, .medium))
            .foregroundStyle(P.ink)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.button).fill(P.surfaceRaised))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.button).stroke(P.hairlineStrong, lineWidth: 0.5))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct LinkButton: ButtonStyle {
    var color: Color = P.ink2
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(T.callout).foregroundStyle(color).opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Switch tinted Canopy in every window state (the system switch greys out
/// in inactive windows, which reads as "off").
struct CanopySwitch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            Button { configuration.isOn.toggle() } label: {
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule().fill(configuration.isOn ? P.canopy : P.ink.opacity(0.14)).frame(width: 32, height: 19)
                    Circle().fill(configuration.isOn ? P.onCanopy : P.ink.opacity(0.85)).shadow(color: .black.opacity(0.2), radius: 1, y: 0.5).frame(width: 15, height: 15).padding(2)
                }
                .animation(Theme.Motion.snappy, value: configuration.isOn)
            }
            .buttonStyle(.plain)
            .accessibilityValue(configuration.isOn ? "on" : "off")
        }
    }
}

struct FormHeader: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text.uppercased()).font(T.monoSized(10, .medium)).tracking(0.8).foregroundStyle(P.ink3) }
}

/// Top-level navigation inside the popover.
enum PopoverTab: String, CaseIterable, Identifiable {
    case ask = "Ask", memory = "Memory", activity = "Activity"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .ask: return "waveform"
        case .memory: return "brain.head.profile"
        case .activity: return "clock.arrow.circlepath"
        }
    }
}

struct TabBar: View {
    @Binding var tab: PopoverTab
    var badge: [PopoverTab: String] = [:]
    @Namespace private var ns
    var body: some View {
        HStack(spacing: 2) {
            ForEach(PopoverTab.allCases) { t in
                Button { withAnimation(Theme.Motion.snappy) { tab = t } } label: {
                    HStack(spacing: 5) {
                        Image(systemName: t.symbol).font(.system(size: 10.5, weight: .semibold))
                        Text(t.rawValue).font(T.sized(12, .semibold))
                        if let b = badge[t] {
                            Text(b).font(T.monoSized(9.5, .semibold)).foregroundStyle(P.onCanopy)
                                .padding(.horizontal, 4).frame(height: 14)
                                .background(Capsule().fill(P.canopy))
                        }
                    }
                    .foregroundStyle(tab == t ? P.ink : P.ink3)
                    .frame(maxWidth: .infinity).frame(height: 28)
                    .background {
                        if tab == t {
                            RoundedRectangle(cornerRadius: Theme.Radius.segment).fill(P.surfaceRaised)
                                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.segment).stroke(P.hairlineStrong, lineWidth: 0.5))
                                .matchedGeometryEffect(id: "tab", in: ns)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.rawValue)
                .accessibilityAddTraits(tab == t ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.segment + 2).fill(P.surfaceSunken))
    }
}

func formatDuration(_ s: Double) -> String {
    if s < 10 { return String(format: "%.1f s", s) }
    if s < 60 { return String(format: "%.0f s", s) }
    if s < 3600 { return String(format: "%.0f min", s / 60) }
    return String(format: "%.0f h", s / 3600)
}
