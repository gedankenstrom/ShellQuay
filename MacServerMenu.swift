import AppKit
import SwiftUI

private enum ShellQuayMark {
    static let menuImage: NSImage = {
        let image = NSImage(size: NSSize(width: 20, height: 20), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            context.scaleBy(x: 20.0 / 64.0, y: 20.0 / 64.0)
            context.translateBy(x: -10, y: -4)
            NSColor.black.setStroke()
            let frame = NSBezierPath()
            frame.move(to: NSPoint(x: 50, y: 22))
            frame.line(to: NSPoint(x: 18, y: 22))
            frame.line(to: NSPoint(x: 18, y: 57))
            frame.line(to: NSPoint(x: 57, y: 57))
            frame.line(to: NSPoint(x: 57, y: 33))
            frame.lineWidth = 5
            frame.lineJoinStyle = .round
            frame.stroke()
            let prompt = NSBezierPath()
            prompt.move(to: NSPoint(x: 25, y: 33))
            prompt.line(to: NSPoint(x: 33, y: 40))
            prompt.line(to: NSPoint(x: 25, y: 47))
            prompt.move(to: NSPoint(x: 38, y: 47))
            prompt.line(to: NSPoint(x: 47, y: 47))
            prompt.lineWidth = 4
            prompt.lineCapStyle = .round
            prompt.lineJoinStyle = .round
            prompt.stroke()
            NSColor.black.setFill()
            NSBezierPath(rect: NSRect(x: 53, y: 15, width: 13, height: 13)).fill()
            context.restoreGState()
            return true
        }
        image.isTemplate = true
        return image
    }()
}

private struct Server: Identifiable, Equatable {
    let id: Int
    let name: String
    let target: String
    let transport: String
    let group: String?

    var command: String {
        if transport == "ssh" { return "ssh \(target)" }
        return "mosh \(target)"
    }
}

private enum ServerStore {
    static let fileURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/ShellQuay/servers.conf")
    static let legacyJSONURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/ShellQuay/servers.json")

    // Shown until the user creates a server list.
    static let defaults: [Server] = [
        Server(id: 0, name: "Beispiel SSH", target: "benutzer@server1.example.com", transport: "ssh", group: "Beispiele"),
        Server(id: 1, name: "Beispiel Mosh", target: "benutzer@server2.example.com", transport: "mosh", group: "Beispiele"),
        Server(id: 2, name: "Beispiel Direktverbindung", target: "benutzer@server3.example.com", transport: "ssh", group: nil)
    ]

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
        raw.enumerated().compactMap { index, item -> Server? in
            guard let name = item["name"], let target = item["target"],
                  !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  target.range(of: #"\A(?:[A-Za-z0-9_][A-Za-z0-9_.-]*@)?[A-Za-z0-9_:][A-Za-z0-9_.:-]*\z"#, options: .regularExpression) != nil else { return nil }
            let requestedTransport = (item["transport"] ?? item["protocol"] ?? "mosh").lowercased()
            let transport = requestedTransport == "ssh" ? "ssh" : "mosh"
            let group = item["group"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            return Server(id: index, name: name, target: target, transport: transport,
                          group: group?.isEmpty == false ? group : nil)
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
        var text = "# ShellQuay – Serverliste\n# Pro Server einen [server]-Abschnitt verwenden.\n# transport ist mosh oder ssh; ohne Angabe wird mosh verwendet.\n# group ist optional und erstellt ein Untermenü.\n# target hat das Format benutzer@ip-adresse.\n\n"
        for server in servers {
            text += "[server]\nname=\(server.name)\ntarget=\(server.target)\ntransport=\(server.transport)\n"
            if let group = server.group { text += "group=\(group)\n" }
            text += "\n"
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

private enum ServerMenuEntry: Identifiable {
    case server(Server)
    case group(String, [Server])

    var id: String {
        switch self {
        case .server(let server): return "server:\(server.id)"
        case .group(let name, _): return "group:\(name)"
        }
    }

    static func grouped(_ servers: [Server]) -> [ServerMenuEntry] {
        var entries: [ServerMenuEntry] = []
        for server in servers {
            guard let group = server.group else {
                entries.append(.server(server))
                continue
            }
            if let index = entries.firstIndex(where: {
                if case .group(let name, _) = $0 { return name == group }
                return false
            }), case .group(let name, let members) = entries[index] {
                entries[index] = .group(name, members + [server])
            } else {
                entries.append(.group(group, [server]))
            }
        }
        return entries
    }
}

@MainActor
private final class ServerMenuStore: ObservableObject {
    @Published private(set) var servers = ServerStore.load()
    private var timer: Timer?

    func reload() {
        let updated = ServerStore.load()
        if updated != servers { servers = updated }
    }

    init() {
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.reload()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}

@main
struct ShellQuayApp: App {
    @StateObject private var store = ServerMenuStore()

    var body: some Scene {
        MenuBarExtra {
            ForEach(ServerMenuEntry.grouped(store.servers)) { entry in
                switch entry {
                case .server(let server):
                    serverButton(server)
                case .group(let name, let servers):
                    Menu(name) {
                        ForEach(servers) { server in
                            serverButton(server)
                        }
                    }
                }
            }
            Divider()
            Menu("Einstellungen") {
                Button("Serverliste bearbeiten …") {
                    ServerStore.edit()
                }
                Button("Konfiguration neu laden") {
                    store.reload()
                }
                Divider()
                Button("Berechtigungen …") {
                    showPermissionHelp()
                }
            }
            Button("Beenden") {
                NSApplication.shared.terminate(nil)
            }
        } label: {
            Image(nsImage: ShellQuayMark.menuImage)
                .accessibilityLabel("ShellQuay")
        }
        .menuBarExtraStyle(.menu)
    }

    private func serverButton(_ server: Server) -> some View {
        Button(server.name) { connect(to: server) }
    }

    private func connect(to server: Server) {
        // On a cold launch, reuse Terminal's startup window if it creates one.
        let source = """
        if application "Terminal" is running then
            tell application "Terminal"
                do script in new tab "\(server.command)"
                activate
            end tell
        else
            tell application "Terminal" to launch
            tell application "Terminal"
                repeat 15 times
                    if (count of windows) > 0 then exit repeat
                    delay 0.1
                end repeat
                if (count of windows) > 0 then
                    if busy of selected tab of front window then
                        do script in new tab "\(server.command)"
                    else
                        do script "\(server.command)" in selected tab of front window
                    end if
                else
                    do script "\(server.command)"
                end if
                activate
            end tell
        end if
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
            alert.informativeText += "\n\nPrüfe Systemeinstellungen → Datenschutz & Sicherheit → Automation → ShellQuay → Terminal."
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
        alert.informativeText = "Aktiviere unter „Systemeinstellungen → Datenschutz & Sicherheit → Automation → ShellQuay“ den Zugriff auf Terminal. Der Eintrag erscheint nach der ersten Anfrage."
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
