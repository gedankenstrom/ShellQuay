import AppKit
import SwiftUI

private struct Server: Identifiable {
    let name: String
    let target: String
    let transport: String
    let id = UUID()

    var command: String {
        if transport == "ssh" { return "ssh \(target)" }
        return "mosh \(target)"
    }
}

private enum ServerStore {
    static let fileURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Server Login/servers.conf")
    static let legacyJSONURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Server Login/servers.json")

    // User-specific servers belong in Application Support, not in the app source.
    static let defaults: [Server] = []

    static func load() -> [Server] {
        if let text = try? String(contentsOf: fileURL, encoding: .utf8) {
            let entries = parseConfig(text)
            return entries
        }
        if FileManager.default.fileExists(atPath: fileURL.path) { return [] }
        if let data = try? Data(contentsOf: legacyJSONURL),
           let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: String]] {
            let entries = parseEntries(raw)
            if !entries.isEmpty { return entries }
        }
        return defaults
    }

    private static func parseEntries(_ raw: [[String: String]]) -> [Server] {
        raw.compactMap { item -> Server? in
            guard let name = item["name"], let target = item["target"],
                  !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  target.range(of: #"\A(?:[A-Za-z0-9_][A-Za-z0-9_.-]*@)?[A-Za-z0-9_:][A-Za-z0-9_.:-]*\z"#, options: .regularExpression) != nil else { return nil }
            let requestedTransport = (item["transport"] ?? item["protocol"] ?? "mosh").lowercased()
            let transport = requestedTransport == "ssh" ? "ssh" : "mosh"
            return Server(name: name, target: target, transport: transport)
        }
    }

    private static func parseConfig(_ text: String) -> [Server] {
        var sections: [[String: String]] = []
        var current: [String: String] = [:]
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line == "[server]" {
                if !current.isEmpty { sections.append(current) }
                current = [:]
                continue
            }
            guard let equals = line.firstIndex(of: "=") else { continue }
            let key = line[..<equals].trimmingCharacters(in: .whitespacesAndNewlines)
            let value = line[line.index(after: equals)...].trimmingCharacters(in: .whitespacesAndNewlines)
            current[key] = value
        }
        if !current.isEmpty { sections.append(current) }
        return parseEntries(sections)
    }

    private static func configText(_ servers: [Server]) -> String {
        var text = "# Server Login – Serverliste\n# Pro Server einen [server]-Abschnitt verwenden.\n# transport ist mosh oder ssh; ohne Angabe wird mosh verwendet.\n# target hat das Format benutzer@ip-adresse.\n\n"
        for server in servers {
            text += "[server]\nname=\(server.name)\ntarget=\(server.target)\ntransport=\(server.transport)\n\n"
        }
        return text
    }

    static func edit() {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: fileURL.path) {
                try configText(load()).write(to: fileURL, atomically: true, encoding: .utf8)
            }
            NSWorkspace.shared.open([fileURL], withApplicationAt: URL(fileURLWithPath: "/System/Applications/TextEdit.app"),
                                    configuration: .init()) { _, error in
                if let error {
                    DispatchQueue.main.async { NSAlert(error: error).runModal() }
                }
            }
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}

@main
struct MacServerMenuApp: App {
    private var servers: [Server] { ServerStore.load() }

    var body: some Scene {
        MenuBarExtra("Server Login", systemImage: "server.rack") {
            ForEach(servers) { server in
                Button(server.name) {
                    connect(to: server)
                }
            }
            Divider()
            Button("Serverliste bearbeiten …") {
                ServerStore.edit()
            }
            Button("Berechtigungen …") {
                showPermissionHelp()
            }
            Button("Beenden") {
                NSApplication.shared.terminate(nil)
            }
        }
        .menuBarExtraStyle(.menu)
    }

    private func connect(to server: Server) {
        // Terminal chooses the front tab group or creates the first window.
        let source = """
        tell application "Terminal"
            do script in new tab "\(server.command)"
            activate
        end tell
        """
        var compileError: NSDictionary?
        guard let script = NSAppleScript(source: source),
              script.compileAndReturnError(&compileError) else {
            let alert = NSAlert()
            alert.messageText = "Terminal-Befehl nicht verfügbar"
            alert.informativeText = "Diese App benötigt eine Terminal-Version mit dem AppleScript-Befehl „do script in new tab“. " + (compileError?[NSAppleScript.errorMessage] as? String ?? "")
            alert.runModal()
            return
        }

        var error: NSDictionary?
        script.executeAndReturnError(&error)
        if let error {
            let alert = NSAlert()
            alert.messageText = "Verbindung konnte nicht gestartet werden"
            let number = error[NSAppleScript.errorNumber] as? Int ?? 0
            let detail = error[NSAppleScript.errorMessage] as? String ?? error.description
            alert.informativeText = "\(server.name): \(detail) (\(number))"
            guard number == -1743 else {
                alert.runModal()
                return
            }
            alert.informativeText += "\n\nPrüfe Systemeinstellungen → Datenschutz & Sicherheit → Automation → Server Login → Terminal."
            alert.addButton(withTitle: "Systemeinstellungen öffnen")
            alert.addButton(withTitle: "Schließen")
            if alert.runModal() == .alertFirstButtonReturn {
                openPrivacySettings()
            }
        }
    }

    private func showPermissionHelp() {
        let alert = NSAlert()
        alert.messageText = "Freigabe für Terminal-Tabs"
        alert.informativeText = "Aktiviere unter „Systemeinstellungen → Datenschutz & Sicherheit → Automation → Server Login“ den Zugriff auf Terminal. Der Eintrag erscheint nach der ersten Anfrage."
        alert.addButton(withTitle: "Systemeinstellungen öffnen")
        alert.addButton(withTitle: "Schließen")
        if alert.runModal() == .alertFirstButtonReturn {
            openPrivacySettings()
        }
    }

    private func openPrivacySettings() {
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
    }
}
