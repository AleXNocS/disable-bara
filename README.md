# DisableBaramundi

A lightweight PowerShell tray application that automatically stops Windows services matching `*baramundi*` in the background.

## Features

- System tray icon with green (running) / red (stopped) status
- Start / Stop the service killer loop from the tray menu
- **Start with Windows** — registers a Task Scheduler entry that launches the app hidden at every logon with elevated rights
- Single-instance guard — prevents running twice simultaneously
- Minimal resource usage — sleeps 55 seconds between each kill attempt

## How it works

The background loop runs continuously:
- Stops all services matching `*baramundi*` using `Stop-Service -Force`
- Sleeps 55 seconds
- Repeats 6 times per cycle, then starts over

## Requirements

- Windows 10 / 11
- PowerShell 5.0 or later
- Administrator rights (required to stop services)

## First launch

Run elevated (right-click → Run as administrator) or from an admin PowerShell terminal:

```powershell
powershell.exe -ExecutionPolicy Bypass -WindowStyle Hidden -File "DisableBaramundi.ps1"
```

A tray icon appears and the loop starts automatically.

## Auto-start with Windows

Right-click the tray icon → **Start with Windows** to register the Task Scheduler entry.

Verify it worked:

```powershell
Get-ScheduledTask -TaskName "DisableBaramundiService" | Select-Object TaskName, State, Triggers
```

---

# DisableBaramundi (Deutsch)

Eine schlanke PowerShell-Tray-Anwendung, die automatisch Windows-Dienste mit dem Namen `*baramundi*` im Hintergrund stoppt.

## Funktionen

- Tray-Symbol mit grünem (aktiv) / rotem (gestoppt) Status
- Start / Stopp der Schleife über das Tray-Menü
- **Mit Windows starten** — erstellt einen Task-Scheduler-Eintrag, der die App bei jeder Anmeldung versteckt mit erhöhten Rechten startet
- Einzelinstanz-Schutz — verhindert doppelten Start
- Geringer Ressourcenverbrauch — 55 Sekunden Pause zwischen den Versuchen

## Funktionsweise

Die Hintergrundschleife läuft kontinuierlich:
- Stoppt alle Dienste, die `*baramundi*` im Namen enthalten, mit `Stop-Service -Force`
- Wartet 55 Sekunden
- Wiederholt dies 6 Mal pro Zyklus, dann beginnt alles von vorne

## Voraussetzungen

- Windows 10 / 11
- PowerShell 5.0 oder höher
- Administratorrechte (zum Stoppen von Diensten erforderlich)

## Erster Start

Als Administrator ausführen (Rechtsklick → Als Administrator ausführen) oder aus einem Admin-PowerShell-Terminal:

```powershell
powershell.exe -ExecutionPolicy Bypass -WindowStyle Hidden -File "DisableBaramundi.ps1"
```

Das Tray-Symbol erscheint und die Schleife startet automatisch.

## Autostart mit Windows

Rechtsklick auf das Tray-Symbol → **Mit Windows starten**, um den Task-Scheduler-Eintrag zu registrieren.

Überprüfung:

```powershell
Get-ScheduledTask -TaskName "DisableBaramundiService" | Select-Object TaskName, State, Triggers
```
