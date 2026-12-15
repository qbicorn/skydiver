import AppKit
import SwiftUI

/// Skydiver design tokens. Every colour, font,
/// radius, spring and timing used by the overlay and the app comes from here.
public enum Theme {
    /// Light/dark colour from two hex values (alpha optional).
    static func dynamic(_ light: UInt32, _ dark: UInt32, la: CGFloat = 1, da: CGFloat = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { app in
            let isDark = app.bestMatch(from: [.darkAqua, .vibrantDark, .accessibilityHighContrastDarkAqua]) != nil
            return isDark ? NSColor(hex: dark, alpha: da) : NSColor(hex: light, alpha: la)
        })
    }

    /// Tarfase palette: near-black surfaces, cream ink, one lime accent (dark),
    /// and the Tarfase Hub light tokens (ink #111, lime 700) in light mode.
    public enum Palette {
        /// The accent: lime. Named for the canopy, the part of the jump you watch.
        public static let canopy = dynamic(0x4D7C0F, 0xC3F53C)
        public static let canopyHi = dynamic(0x65A30D, 0xD6FA75)
        public static let canopyDeep = dynamic(0x3F6212, 0xA3D41F)
        public static let canopySoft = dynamic(0x4D7C0F, 0xC3F53C, la: 0.12, da: 0.14)
        /// Ink drawn on top of the accent.
        public static let onCanopy = dynamic(0xFBF9EC, 0x0A0A0A)
        /// Primary action: ink on cream in dark mode, cream on ink in light mode.
        public static let action = dynamic(0x111111, 0xFBF9EC)
        public static let actionPressed = dynamic(0x2A2A2A, 0xE6E3D1)
        public static let onAction = dynamic(0xFBF9EC, 0x0A0A0A)
        public static let sky = dynamic(0x6D5BD0, 0xA99BF0)
        public static let hold = dynamic(0xB45309, 0xF5B83D)
        public static let holdDeep = dynamic(0x92400E, 0xD99A1E)
        public static let cutaway = dynamic(0xDC2626, 0xFF6B6B)
        public static let landed = dynamic(0x4D7C0F, 0xC3F53C)
        public static let ink = dynamic(0x111111, 0xFBF9EC)
        public static let ink2 = dynamic(0x55554F, 0xA8A89E)
        public static let ink3 = dynamic(0x8A8A82, 0x76766F)
        public static let hairline = dynamic(0x111111, 0xFBF9EC, la: 0.10, da: 0.08)
        public static let hairlineStrong = dynamic(0x111111, 0xFBF9EC, la: 0.16, da: 0.15)
        public static let surface = dynamic(0xFBFBF9, 0x121212)
        public static let surfaceRaised = dynamic(0xFFFFFF, 0x1A1A1A)
        public static let surfaceSunken = dynamic(0xF2F2EE, 0x0A0A0A)
        public static let materialTint = dynamic(0xFBFBF9, 0x0F0F0F, la: 0.78, da: 0.86)
        public static let stratos = Color(nsColor: NSColor(hex: 0x0A0A0A))
        /// The on-screen companion is always brand lime with a near-black edge, so it
        /// reads on light and dark apps alike.
        public static let buddy = Color(nsColor: NSColor(hex: 0xC3F53C))
        public static let buddyHi = Color(nsColor: NSColor(hex: 0xDDFB86))
        public static let buddyDeep = Color(nsColor: NSColor(hex: 0x9CCB1E))
        public static let buddyEdge = Color(nsColor: NSColor(hex: 0x0A0A0A))
    }

    public enum Gradient {
        public static func colors(for s: BuddyState) -> [Color] {
            switch s {
            case .waiting, .paused: return [Palette.hold.opacity(0.85), Palette.hold, Palette.holdDeep]
            case .error: return [Palette.cutaway.opacity(0.85), Palette.cutaway, Palette.cutaway]
            default: return [Palette.buddyHi, Palette.buddy, Palette.buddyDeep]
            }
        }
        public static func body(for s: BuddyState) -> LinearGradient {
            LinearGradient(colors: colors(for: s), startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        /// Night sky for onboarding art: the Tarfase tile gradient with a lime horizon.
        public static let altitude = LinearGradient(
            colors: [Color(nsColor: NSColor(hex: 0x161616)), Color(nsColor: NSColor(hex: 0x0B0B0B)), Color(nsColor: NSColor(hex: 0x050505))],
            startPoint: .top, endPoint: .bottom)
        public static let horizon = RadialGradient(
            colors: [Color(nsColor: NSColor(hex: 0xC3F53C, alpha: 0.22)), Color(nsColor: NSColor(hex: 0xC3F53C, alpha: 0))],
            center: .bottom, startRadius: 4, endRadius: 260)
    }

    /// Geist and Geist Mono (bundled, OFL), falling back to the system font.
    public enum Typography {
        static func geist(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
            Fonts.available ? Font.custom("Geist", size: size).weight(weight) : Font.system(size: size, weight: weight)
        }
        static func geistMono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
            Fonts.available ? Font.custom("Geist Mono", size: size).weight(weight) : Font.system(size: size, weight: weight, design: .monospaced)
        }
        public static let display = geist(26, .semibold)
        public static let title = geist(15, .semibold)
        public static let headline = geist(13, .semibold)
        public static let body = geist(13)
        public static let bubble = geist(13.5, .medium)
        public static let label = geist(12, .semibold)
        public static let callout = geist(12)
        public static let caption = geist(11, .medium)
        public static let mono = geistMono(11)
        public static let monoStrong = geistMono(11, .semibold)
        public static func sized(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { geist(size, weight) }
        public static func monoSized(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { geistMono(size, weight) }
    }

    public enum Radius {
        public static let bubble: CGFloat = 14, popover: CGFloat = 16, window: CGFloat = 12, card: CGFloat = 12
        public static let field: CGFloat = 10, button: CGFloat = 8, segment: CGFloat = 8, keycap: CGFloat = 8
    }

    public enum Space {
        public static let s4: CGFloat = 4, s6: CGFloat = 6, s8: CGFloat = 8, s12: CGFloat = 12
        public static let s16: CGFloat = 16, s20: CGFloat = 20, s24: CGFloat = 24, s32: CGFloat = 32
        public static let popoverPadding: CGFloat = 14
    }

    public enum Motion {
        public static var reduce: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
        static func spring(_ r: Double, _ d: Double) -> Animation {
            reduce ? .easeOut(duration: 0.2) : .spring(response: r, dampingFraction: d)
        }
        public static var snappy: Animation { spring(0.28, 0.82) }
        public static var buddy: Animation { spring(0.42, 0.72) }
        public static var soft: Animation { spring(0.55, 0.90) }
        public static var pop: Animation { spring(0.32, 0.60) }
    }

    public enum Duration {
        public static let micro = 0.12, fast = 0.18, base = 0.24, slow = 0.40
    }

    public enum Buddy {
        public static let size: CGFloat = 28
        public static let tip = CGPoint(x: 3, y: 3)
        public static let tipToCenter = CGSize(width: 13, height: 13)
        public static let restOffset = CGSize(width: 24, height: 20)
        public static let breathPeriod: Double = 3.6
        public static func flightDuration(_ d: CGFloat) -> Double { min(max(Double(d) / 1600, 0.28), 0.6) }
        public static func arcLift(_ d: CGFloat) -> CGFloat { min(d * 0.22, 110) }
        public static let trailSamples = 12
        public static let trailStep: Double = 0.022
        public static let maxTilt: Double = 40
        public static let pillGap: CGFloat = 22
    }

    public enum Accessibility {
        public static var increaseContrast: Bool { NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast }
        public static var reduceTransparency: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency }
    }
}

/// What the Drop shows. One mapping from protocol labels, in one place.
public enum BuddyState: String, CaseIterable, Sendable {
    case idle, listening, thinking, working, waiting, paused, error, done

    public init(label: String) {
        switch label {
        case "Listening": self = .listening
        case "Thinking": self = .thinking
        case "Working": self = .working
        case "Paused": self = .paused
        case "Waiting for you": self = .waiting
        default: self = .idle
        }
    }

    public var word: String {
        switch self {
        case .idle: return ""
        case .listening: return "Listening"
        case .thinking: return "Thinking"
        case .working: return "Working"
        case .waiting: return "Waiting for you"
        case .paused: return "Paused"
        case .error: return "Error"
        case .done: return "Done"
        }
    }

    public var dot: Color {
        switch self {
        case .waiting, .paused: return Theme.Palette.hold
        case .error: return Theme.Palette.cutaway
        case .done: return Theme.Palette.landed
        default: return Theme.Palette.canopy
        }
    }
}

/// Registers the bundled Geist fonts for this process (Contents/Resources/Fonts,
/// or SKYDIVER_FONTS_DIR when run outside the app bundle).
public enum Fonts {
    public private(set) static var available = false
    public static func register() {
        guard !available else { return }
        var dirs: [URL] = []
        if let env = ProcessInfo.processInfo.environment["SKYDIVER_FONTS_DIR"] { dirs.append(URL(fileURLWithPath: env)) }
        if let res = Bundle.main.resourceURL { dirs.append(res.appendingPathComponent("Fonts")) }
        for dir in dirs {
            guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { continue }
            let fonts = files.filter { $0.pathExtension.lowercased() == "ttf" }
            guard !fonts.isEmpty else { continue }
            for url in fonts { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
            available = NSFont(name: "Geist-Regular", size: 12) != nil
            if available { return }
        }
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

/// Material that honours Reduce Transparency and Increase Contrast.
public struct FloatingSurface<S: Shape>: ViewModifier {
    let shape: S
    let material: Material
    public func body(content: Content) -> some View {
        let solid = Theme.Accessibility.reduceTransparency || Theme.Accessibility.increaseContrast
            || ProcessInfo.processInfo.environment["SKYDIVER_SOLID"] == "1"
        content
            .background {
                if solid {
                    shape.fill(Theme.Palette.surface)
                } else {
                    shape.fill(material).overlay(shape.fill(Theme.Palette.materialTint))
                }
            }
            .overlay(shape.stroke(Theme.Accessibility.increaseContrast ? Theme.Palette.ink.opacity(0.35) : Theme.Palette.hairline,
                                  lineWidth: Theme.Accessibility.increaseContrast ? 1 : 0.5))
            .shadow(color: .black.opacity(0.16), radius: 9, y: 6)
            .shadow(color: .black.opacity(0.10), radius: 1, y: 1)
    }
}

extension View {
    public func floatingSurface<S: Shape>(_ shape: S, material: Material = .ultraThinMaterial) -> some View {
        modifier(FloatingSurface(shape: shape, material: material))
    }
}
