# Feuerprobe · M0 in Godot

Variante C verbindet eine Immersive Sim mit Koop. Dieser erste technische Ausschnitt testet Maßstab, Bewegung, Türbedienung und LAN-Replikation. Die Sprungprobe ist ein separater Solo-Test. Gegner, Aufträge, Hacking, Aufzugfahrten und die Keycard folgen später. Die Browserpläne laufen unabhängig davon.

## Start auf Windows

Die lokale Fassung startet per Doppelklick auf **build/Feuerprobe.exe**. Das eingebettete Spiel benötigt weder Node.js noch einen installierten Editor. Die EXE ist ein lokaler Build und wird nicht versioniert. Alternativ **project.godot** mit Godot 4.8 Standard öffnen und F5 drücken.

- **Solo** startet auf 111 im Personalgang. Mit WASD bewegen und mit der Maus umsehen. Mit F auf die Tür oder den Leser zielen und öffnen oder schließen. Ein belegter Durchgang hält die Tür offen. Das Ausgabefenster liegt um die Ecke im langen Personalflur.
- **LAN-Runde hosten** startet die Simulation für maximal vier Personen auf dem ersten PC. Esc zeigt die lokalen IPv4-Adressen an. Nur im vertrauten lokalen Netz benutzen. Es gibt keine Anmeldung oder Verschlüsselung.
- **LAN beitreten** verbindet den zweiten PC mit der im Menü eingetragenen Adresse des Hosts über UDP 20801. Beide PCs benötigen dieselbe Fassung. Für zwei Fenster auf demselben PC die EXE zweimal öffnen und 127.0.0.1 verwenden. Bei einer Firewall-Rückfrage nur das private Netz zulassen. Keine Portweiterleitung erforderlich.
- **Sprungprobe** startet über dem Ostdach. Maus dreht die Blick- und Flugrichtung, WASD steuert, Leertaste öffnet den Schirm, Umschalt bremst. Bei 33 m Resthöhe öffnet der Schirm automatisch. Der türkisfarbene Kreis hat 2,5 m Radius. R startet erneut.
- **Esc** gibt die Maus frei und öffnet das Menü. Solo pausiert. In LAN-Runden läuft die Simulation weiter. Wenn der Host die Runde verlässt, kehren die Clients zur Auswahl zurück.

## Projekt und Daten

Godot 4.8 stable Standard, GDScript, Forward+, Windows x86-64. Referenzgerät für den Starttest war ein Ryzen 7 5825U mit integrierter Radeon-Grafik. Der Prototyp verwendet einfache Körper und Beschriftungen. Er bildet einen Grundrissausschnitt mit geschlossenen Grenzen ab.

`tools/level.cjs` übernimmt aus den projekteigenen Plänen den Personalgang, den Personalflur, das Eventbüro, die Öffnungen, den Tisch sowie die östliche Dachfläche und die Kuppel. Neue Daten vom Repository-Stamm mit `node fps/tools/level.cjs` erzeugen. Das Spiel liest die mitgelieferte `layout.json`. Nur bei der Erzeugung und beim Datenvergleich wird Node.js benötigt.

20 Planeinheiten entsprechen einem Meter. Im Büro dient die Schwelle als Ursprung, beim Sprung die Markierung 9. Die Tür ist 1,50 m breit, der engste Durchlass 1,10 m. Zwei Kapseln mit je 0,60 m Durchmesser passen dort nur nacheinander durch.

Der Host berechnet Bewegung, Abstand, Türzustand und Kollisionen. Clients senden Richtung und Blickwinkel. Der Host überträgt Positionsstände mit 30 Hz und Türwechsel zuverlässig. Dies ist ein LAN-Prototyp ohne Vorhersage, Hostwechsel oder Internetvermittlung.

## Tests und Export

Vom Repository-Stamm in PowerShell mit Godot 4.8 und den zugehörigen Windows-Exportvorlagen ausführen.

```powershell
$godot = (Resolve-Path .godot-tools/Godot_v4.8-stable_win64_console.exe).Path
& ./fps/test/run.ps1 -Godot $godot
& $godot --path fps --script res://test/screens.gd
& $godot --headless --path fps --export-release Windows
```

Bei einer anderen Installation den Pfad zur Konsolen-EXE anpassen. Die Testreihe vergleicht den Planexport, prüft die Tür von beiden Seiten, den Einklemmschutz, die Sprungsteuerung und zwei unabhängige Prozesse auf Loopback. Die Bildprüfung legt vier Ansichten in build ab. Für die Abnahme im echten LAN beide Rechner mit demselben Build verbinden, die Tür abwechselnd bedienen und im Personalgang aufeinander zulaufen. Für einen Vierertest zusätzlich im laufenden Spiel mit geöffneter Tür beitreten.
