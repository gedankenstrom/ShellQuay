# Server Login

Eine kleine macOS-Menüleisten-App zum Öffnen von SSH- und Mosh-Verbindungen im Apple Terminal.

## Voraussetzungen

- macOS 13 oder neuer
- Xcode Command Line Tools (`xcode-select --install`)
- `mosh` ist nur für Mosh-Verbindungen erforderlich

## Bauen

Im Terminal in diesem Ordner ausführen:

```sh
./build-app.sh
```

Das Skript erstellt `Server Login.app` neben den Quelldateien. Ziehe die App anschließend nach `/Applications` und starte sie.

## Server einrichten

Wähle im Menüleistensymbol **Serverliste bearbeiten …**. Die Datei wird hier gespeichert:

```text
~/Library/Application Support/Server Login/servers.conf
```

Jeder Server bekommt einen eigenen `[server]`-Abschnitt. `target` hat das Format `benutzer@hostname-oder-ip`; `transport` ist `ssh` oder `mosh`.

```ini
# Beispiel: Server Login Serverliste
# transport kann ssh oder mosh sein. Standard ist mosh.

[server]
name=Mein Server
target=benutzer@server.example.com
transport=ssh

[server]
name=Mein Mosh Server
target=benutzer@192.0.2.10
transport=mosh
```

Die Beispieladressen sind Platzhalter. Trage deine eigenen Server in der Datei unter „Application Support“ ein.

## Terminal-Berechtigung

Für neue Tabs steuert die App Apple Terminal über macOS Automation und System Events. macOS fragt bei der ersten Verbindung nach der Freigabe. Hinweise dazu gibt es im Menü unter **Berechtigungen …**.

## Hinweis zur App-Datei

Dieses Repository enthält den Quellcode und das App-Symbol. Eine fertige, von Apple beglaubigte App ist nicht enthalten. Beim Start selbst gebauter Apps kann macOS zusätzliche Sicherheitsbestätigungen anzeigen.
