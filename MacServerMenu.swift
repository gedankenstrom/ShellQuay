import AppKit
import SwiftUI

private struct Server: Identifiable {
    let name: String
    let target: String
    let transport: String
    var id: String { name }

    var command: String {
        "\(transport == "ssh" ? "ssh" : "mosh") \(target)"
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
            if !entries.isEmpty { return entries }
        }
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
                  !target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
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
            NSWorkspace.shared.activateFileViewerSelecting([fileURL])
        } catch {
            NSLog("Could not open server list: %@", error.localizedDescription)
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
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        .menuBarExtraStyle(.menu)
    }

    private func connect(to server: Server) {
        guard explainTabPermissionIfNeeded() else { return }
        guard let script = NSAppleScript(source: """
        if application "Terminal" is not running then
            tell application "Terminal"
                activate
                repeat 10 times
                    if (count of windows) > 0 then exit repeat
                    delay 0.1
                end repeat
                if (count of windows) > 0 then
                    do script "\(server.command)" in front window
                else
                    do script "\(server.command)"
                end if
            end tell
        else
            tell application "Terminal"
                set windowCount to (count every window)
                if windowCount is 0 then
                    reopen
                    activate
                    delay 0.3
                    do script "\(server.command)" in selected tab of front window
                else
                    reopen
                    activate
                    tell application "System Events"
                        tell process "Terminal"
                            delay 0.2
                            keystroke "t" using {command down}
                        end tell
                    end tell
                    activate
                    do script "\(server.command)" in front window
                end if
            end tell
        end if
        tell application "Terminal" to activate
        """) else { return }

        var error: NSDictionary?
        script.executeAndReturnError(&error)
        if let error {
            let alert = NSAlert()
            alert.messageText = "Verbindung konnte nicht gestartet werden"
            alert.informativeText = "\(server.name): \(error)\n\nPrüfe Systemeinstellungen → Datenschutz & Sicherheit → System & App Protection Override sowie Automation → Server Login → System Events."
            alert.addButton(withTitle: "Systemeinstellungen öffnen")
            alert.addButton(withTitle: "Schließen")
            if alert.runModal() == .alertFirstButtonReturn {
                openPrivacySettings()
            }
        }
    }

    private func explainTabPermissionIfNeeded() -> Bool {
        let key = "didExplainTerminalTabPermission"
        guard !UserDefaults.standard.bool(forKey: key) else { return true }

        let alert = NSAlert()
        alert.messageText = "Server Login braucht Terminal-Steuerung"
        alert.informativeText = "Für zusätzliche Verbindungen öffnet Server Login einen neuen Terminal-Tab mit ⌘T. Dafür verwendet es System Events. Wähle „Weiter“, damit macOS seine Freigabe anzeigen kann."
        alert.addButton(withTitle: "Weiter")
        alert.addButton(withTitle: "Abbrechen")
        guard alert.runModal() == .alertFirstButtonReturn else { return false }
        UserDefaults.standard.set(true, forKey: key)
        return true
    }

    private func showPermissionHelp() {
        let alert = NSAlert()
        alert.messageText = "Freigabe für Terminal-Tabs"
        alert.informativeText = "Server Login nutzt System Events, um ⌘T an Terminal zu senden. Unter macOS 27.3.1 prüfe Systemeinstellungen → Datenschutz & Sicherheit → System & App Protection Override. Erlaube außerdem unter Automation, dass Server Login System Events steuert."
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
