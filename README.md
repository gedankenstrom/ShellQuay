# Server Login

Eine kleine macOS-Menüleisten-App zum Öffnen von SSH- und Mosh-Verbindungen im Apple Terminal.

## Voraussetzungen

- macOS 13 (Ventura) oder neuer als Build-Ziel. Für Verbindungen muss Apple Terminal den AppleScript-Befehl `do script in new tab` unterstützen. Diese Funktion wurde unter macOS 27.3.1 geprüft. Für ältere Versionen ist sie bisher nicht bestätigt.
- Xcode Command Line Tools (`xcode-select --install`)
- `mosh` ist nur für Mosh-Verbindungen erforderlich

## Bauen

Im Terminal in diesem Ordner ausführen:

```sh
zsh ./build-app.sh
```

Das Skript erstellt `build/Server Login.app`. Ziehe die App anschließend nach `/Applications` und starte sie.

## Server einrichten

Wähle im Menüleistensymbol **Einstellungen → Serverliste bearbeiten …**. Die Datei wird hier gespeichert:

```text
~/Library/Application Support/Server Login/servers.conf
```

Jeder Server bekommt einen eigenen `[server]`-Abschnitt. `target` hat das Format `benutzer@hostname-oder-ip`; `transport` ist `ssh` oder `mosh`. Mit `group` kannst du ein Untermenü anlegen.

```ini
# Beispiel: Server Login Serverliste
# transport kann ssh oder mosh sein. Standard ist mosh.

[server]
name=Mein Server
target=benutzer@server.example.com
transport=ssh
group=Debian

[server]
name=Mein Mosh Server
target=benutzer@192.0.2.10
transport=mosh
group=Raspberry Pi
```

Die Beispieladressen sind Platzhalter. Trage deine eigenen Server in der Datei unter „Application Support“ ein.

Server mit demselben `group`-Namen erscheinen im selben Untermenü. Die Reihenfolge ergibt sich aus der Datei. Ohne `group` erscheint der Server direkt im Hauptmenü. Änderungen werden nach dem Speichern automatisch übernommen.

## Terminal-Berechtigung

Für neue Tabs steuert die App Apple Terminal über macOS Automation. Der native Befehl öffnet einen Tab im vordersten Terminal-Fenster oder legt das erste Fenster an. Bedienungshilfen sind dafür nicht erforderlich. macOS fragt bei der ersten Verbindung nach der Freigabe. Hinweise dazu gibt es unter **Einstellungen → Berechtigungen …**.

## Hinweis zur App-Datei

Dieses Repository enthält den Quellcode und das App-Symbol. Eine fertige, von Apple beglaubigte App ist nicht enthalten. Beim Start selbst gebauter Apps kann macOS zusätzliche Sicherheitsbestätigungen anzeigen.

## Hinweise zur Serverliste

„Serverliste bearbeiten …“ öffnet die Datei in TextEdit. Unter „Konfiguration neu laden“ kannst du die gespeicherte Liste sofort einlesen. Änderungen werden auch automatisch übernommen. Eine vorhandene leere servers.conf bleibt leer. Die alte servers.json wird nur geladen, wenn servers.conf fehlt.

Verwende einen Hostnamen, eine IP-Adresse oder einen SSH-Alias, optional mit Benutzername und @. Einträge mit Leerzeichen, Shell-Sonderzeichen oder zusätzlichen Optionen werden übersprungen. Der Build ist für die Prozessorarchitektur des jeweiligen Macs ausgelegt.
