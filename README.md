# ShellQuay

<img src="ShellQuayIcon.svg" width="96" height="96" alt="ShellQuay Symbol">

ShellQuay öffnet SSH- und Mosh-Verbindungen aus der macOS-Menüleiste direkt im Apple Terminal. Deine Serverliste bleibt auf deinem Mac.

## Funktionen

- Verbindungen in neuen Terminal-Tabs öffnen
- Server in frei benannten Untermenüs gruppieren
- SSH oder Mosh pro Server auswählen
- Serverliste bearbeiten und gespeicherte Änderungen automatisch übernehmen

## Voraussetzungen

- macOS 13 oder neuer. Terminal muss neue Tabs über die macOS-Automation öffnen können.
- Xcode Command Line Tools für die Installation aus dem Quellcode
- Für Mosh zusätzlich `mosh` auf dem Mac und `mosh-server` auf dem Zielserver. Die Verbindung benötigt einen erreichbaren UDP-Port.
- SSH-Zugang zum jeweiligen Server

## Installation

Falls die Command Line Tools fehlen, installiere sie im Terminal.

```sh
xcode-select --install
```

Lade das Repository herunter und baue die App im Terminal.

```sh
git clone https://github.com/gedankenstrom/ShellQuay.git
cd ShellQuay
zsh ./build-app.sh
```

Öffne anschließend `build/ShellQuay.app` oder verschiebe die App zuerst nach „Programme“. Das Symbol erscheint in der Menüleiste.

## Server einrichten

Öffne das Menüleistensymbol und wähle **Einstellungen → Serverliste bearbeiten …**. Die Datei öffnet sich in TextEdit und liegt unter

```text
~/Library/Application Support/ShellQuay/servers.conf
```

Eine vorhandene Serverliste aus dem früheren Ordner `Server Login` kann manuell in den neuen Ordner kopiert werden.

Bei einer neuen Installation zeigt das Menü Beispieldienste unter **Beispiele** und eine direkte Beispielverbindung. Beim ersten Bearbeiten werden diese Einträge in die Serverliste geschrieben. Ersetze die Platzhalter durch deine Server oder entferne die Beispielabschnitte.

Lege für jeden Server einen `[server]`-Abschnitt an.

```ini
# group ist optional. Beispiel: group=Debian
# Server mit gleichem group-Wert erscheinen im selben Untermenü.
# Ohne group steht der Server direkt im Hauptmenü.
# Die Reihenfolge folgt der Serverliste.

[server]
name=Mein Server
target=benutzer@server.example.com
transport=ssh
group=Debian

[server]
name=Mein Mosh Server
target=benutzer@192.0.2.10
transport=mosh
group=Debian

[server]
name=Direktverbindung
target=benutzer@anderer-server.example.com
transport=ssh
```

- `name` bestimmt die Anzeige im Menü.
- `target` enthält den Hostnamen, die IP-Adresse oder einen SSH-Alias, optional mit `benutzer@` davor.
- `transport` ist `ssh` oder `mosh`. Ohne Angabe verwendet die App Mosh.
- `group` ist optional. Gleiche Gruppennamen bilden ein Untermenü. Die Reihenfolge folgt der Datei. Ohne Gruppe erscheint der Server direkt im Hauptmenü.

Speichere die Datei in TextEdit. Die App übernimmt Änderungen automatisch. Über **Einstellungen → Konfiguration neu laden** kannst du die Liste auch sofort aktualisieren.

## macOS-Berechtigung

Beim ersten Verbindungsaufbau fragt macOS nach der Erlaubnis, Terminal zu steuern. Erlaube den Zugriff, damit die App Tabs öffnen kann.

Falls die Freigabe fehlt, öffne **Systemeinstellungen → Datenschutz & Sicherheit → Automation → ShellQuay** und aktiviere Terminal. Über **Einstellungen → Berechtigungen …** gelangst du zu den Systemeinstellungen.
