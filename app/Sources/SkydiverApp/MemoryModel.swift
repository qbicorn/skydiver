import AppKit
import Foundation
import SkydiverClient
import SkydiverCore

/// Tarfase memory as the app shows it. The brain owns the real thing; the app
/// asks the same Python (`skydiver memory --json`) so both read the same key,
/// the same decisions and the same notes. Nothing here sends screen, audio or
/// words to Tarfase: it only reads the team's approved decisions.
final class MemoryModel: ObservableObject {
    struct Decision: Codable, Identifiable, Equatable {
        var title: String
        var choice: String
        var rationale: String
        var workspace: String
        var team: Bool
        var stale: Bool
        var id: String { title }
    }

    struct Snapshot: Codable {
        var status: String
        var source: String
        var note: String
        var decisions: [Decision]
        var notes: [String]
    }

    enum Status: Equatable {
        case unchecked, checking, ready, empty, notConnected, off, error(String), noBrain
    }

    @Published var status: Status = .unchecked
    @Published var source = ""
    @Published var decisions: [Decision] = []
    @Published var notes: [String] = []
    @Published var checkedAt: Date?

    /// The Tarfase CLI the user installs with one line (tarfase.com).
    static let cliPath = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tarfase/bin/tarfase").path
    static let installLine = "curl -fsSL https://tarfase.com/install.sh | bash"
    var cliInstalled: Bool { FileManager.default.isExecutableFile(atPath: Self.cliPath) }

    var connected: Bool { status == .ready || status == .empty }

    var headline: String {
        switch status {
        case .unchecked, .checking: return "Checking Tarfase"
        case .ready: return "\(decisions.count) decision\(decisions.count == 1 ? "" : "s") ready"
        case .empty: return "Connected, no decisions yet"
        case .notConnected: return "Not connected"
        case .off: return "Off"
        case .error: return "Tarfase did not answer"
        case .noBrain: return "Brain not installed"
        }
    }

    var detail: String {
        switch status {
        case .unchecked, .checking: return "Looking for the key tarfase connect saved."
        case .ready, .empty: return "Key from \(source). Skydiver reads approved decisions only."
        case .notConnected: return "Connect once and ask out loud: \u{201C}what did we decide about auth?\u{201D}"
        case .off: return "Turn it on in Settings > Memory."
        case .error(let why): return why
        case .noBrain: return BrainLaunch.notInstalledMessage
        }
    }

    /// Runs `skydiver memory --json` off the main thread. `mode` is the app
    /// setting (auto | key | off); `key` a pasted Tarfase key, if any.
    func refresh(mode: String, key: String?) {
        if status != .checking { status = .checking }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = Self.run(mode: mode, key: key)
            DispatchQueue.main.async { self?.apply(result) }
        }
    }

    private func apply(_ result: Result<Snapshot, MemoryError>) {
        checkedAt = Date()
        switch result {
        case .failure(.noBrain): status = .noBrain
        case .failure(.failed(let why)): status = .error(why)
        case .success(let s):
            source = s.source
            decisions = s.decisions
            notes = s.notes
            switch s.status {
            case "ready": status = .ready
            case "empty": status = .empty
            case "no-key": status = .notConnected
            case "off": status = .off
            default: status = .error(s.note.isEmpty ? "Tarfase did not answer." : s.note)
            }
        }
    }

    enum MemoryError: Error { case noBrain, failed(String) }

    static func run(mode: String, key: String?) -> Result<Snapshot, MemoryError> {
        guard let cmd = try? BrainLaunch.cli(["memory", "--json"], install: BrainProcess.readInstall(),
                                             bundlePath: Bundle.main.bundlePath, uvCandidates: BrainProcess.uvCandidates,
                                             exists: { FileManager.default.fileExists(atPath: $0) })
        else { return .failure(.noBrain) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: cmd.executable)
        p.arguments = cmd.arguments
        var env = ProcessInfo.processInfo.environment
        env["SKYDIVER_TARFASE"] = mode
        env["PYTHONUNBUFFERED"] = "1"
        if let key, !key.isEmpty { env[BrainLaunch.tarfaseKeyAccount] = key }
        p.environment = env
        let out = Pipe()
        p.standardOutput = out
        p.standardError = Pipe()
        do { try p.run() } catch { return .failure(.failed("Could not run the brain: \(error.localizedDescription)")) }
        let killer = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 25, execute: killer)
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        killer.cancel()
        guard let line = String(decoding: data, as: UTF8.self).split(separator: "\n").last(where: { $0.hasPrefix("{") }),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: Data(line.utf8))
        else { return .failure(.failed("Tarfase memory gave no answer. See ~/Library/Logs/Skydiver/brain.log")) }
        return .success(snap)
    }

    /// One click: a Terminal window that installs the Tarfase CLI if needed,
    /// then runs `tarfase connect` (it opens tarfase.com to sign in). The
    /// script is written by us and shown in full in that window; no Apple
    /// Events permission is needed to open a .command file.
    func connectWithCLI() {
        let script = """
        #!/bin/bash
        # Skydiver: connect Tarfase memory. Safe to close at any time.
        set -e
        echo "Skydiver · connecting Tarfase memory"
        echo
        if [ ! -x "$HOME/.tarfase/bin/tarfase" ]; then
          echo "Installing the Tarfase CLI from tarfase.com"
          \(Self.installLine)
        fi
        "$HOME/.tarfase/bin/tarfase" connect
        echo
        echo "Done. Go back to Skydiver and press Check again."
        """
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("skydiver-\(UUID().uuidString.prefix(8))")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("Connect Tarfase.command")
        do {
            try script.write(to: url, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
            NSWorkspace.shared.open(url)
        } catch {
            status = .error("Could not open Terminal. Run: \(Self.installLine) && tarfase connect")
        }
    }
}
