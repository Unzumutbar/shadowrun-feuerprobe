# Feuerprobe · M1 – Die Keycard

Dieser spielbare Ausschnitt verbindet Schleichen und Täuschung mit Koop. Die Crew soll die Vault-Keycard auf 111 beschaffen. Der Träger bringt sie zum türkis beleuchteten Treffpunkt am Westende des Personalgangs. Die Sprungprobe bleibt ein separater Solo-Test. Die Browserpläne laufen unabhängig davon.

## Die Karte beschaffen

Mit **E** am Ziel interagieren. **Strg** halten, um langsamer und geduckt zu schleichen. Die Wache dreht sich zu lauten Schritten um und blickt durch das Ausgabefenster. Der Verdacht sinkt, sobald sich ein Runner aus der Wahrnehmung löst. Bei 100 Prozent wird die ganze Crew gemeldet. Die Flucht bleibt möglich, aber die freiwillige Ausgabe ist dann gesperrt.

1. **Dienstauftrag** – Am goldenen Terminal auf der Westseite Schicht 04 fälschen. Nach Osten zum Durchgang gehen und die Wache vor dem Ausgabefenster ansprechen. Mit 1 Kades Auftrag vorgeben, mit 2 eine fehlende Lieferung melden oder mit 3 abbrechen. Die Ausgabe verlangt einen eigenen Dienstausweis.
2. **Büro** – Gegenüber der Bürotür am Kameraterminal eine 20 Sekunden lange Schleife starten. Die Bürotür mit F öffnen und zur schwarzen Kassette am Ausgabefenster schleichen. Warten, bis die Wache wegsieht. Die Kamera und die Wache beobachten das Büro unabhängig voneinander.
3. **Koop** – Während ein Runner an der Ausgabe mit 2 einen Anruf bei der Küche auslöst, hat die Crew 16 Sekunden Zeit, die Karte unbeobachtet von der Wache zu nehmen. Verlässt der Träger das Spiel, bleibt die Karte an seinem letzten Standort liegen. Zum Aufheben nach unten sehen.

Die Wache hält ihren Posten. Verfolgung, Kampf, freie Gespräche und weitere Etagen sind noch nicht umgesetzt. Der Alarm ist für diese Probe ein gemeinsamer Status mit Einfluss auf die Ausgabe und Auswertung. Für eine neue Runde im Menü zur Auswahl zurückkehren.

## Start auf Windows

Die lokale Fassung startet per Doppelklick auf **build/Feuerprobe.exe**. Das eingebettete Spiel benötigt weder Node.js noch einen installierten Editor. Die EXE ist ein lokaler Build und wird nicht versioniert. Alternativ **project.godot** mit Godot 4.8 Standard öffnen und F5 drücken.

- **Solo** startet auf 111 im Personalgang. Mit WASD bewegen und mit der Maus umsehen. Mit F auf die Tür oder den Leser zielen und öffnen oder schließen. Ein belegter Durchgang hält die Tür offen. Das Ausgabefenster liegt um die Ecke im langen Personalflur.
- **LAN-Runde hosten** startet die Simulation für maximal vier Personen auf dem ersten PC. Esc zeigt die lokalen IPv4-Adressen an. Nur im vertrauten lokalen Netz benutzen. Es gibt keine Anmeldung oder Verschlüsselung.
- **LAN beitreten** verbindet den zweiten PC mit der im Menü eingetragenen Adresse des Hosts über UDP 20801. Beide PCs benötigen dieselbe Fassung. Für zwei Fenster auf demselben PC die EXE zweimal öffnen und 127.0.0.1 verwenden. Bei einer Firewall-Rückfrage nur das private Netz zulassen. Keine Portweiterleitung erforderlich.
- **Sprungprobe** startet über dem Ostdach. Maus dreht die Blick- und Flugrichtung, WASD steuert, Leertaste öffnet den Schirm, Umschalt bremst. Bei 33 m Resthöhe öffnet der Schirm automatisch. Der türkisfarbene Kreis hat 2,5 m Radius. R startet erneut.
- **Esc** gibt die Maus frei und öffnet das Menü. Solo pausiert. In LAN-Runden läuft die Simulation weiter. Wenn der Host die Runde verlässt, kehren die Clients zur Auswahl zurück.

## Projekt und Daten

Godot 4.8 stable Standard, GDScript, Forward+, Windows x86-64. Referenzgerät für den Starttest war ein Ryzen 7 5825U mit integrierter Radeon-Grafik. Der Prototyp verwendet einfache Körper und Beschriftungen. Er bildet einen Grundrissausschnitt mit geschlossenen Grenzen ab.

`tools/level.cjs` übernimmt aus den projekteigenen Plänen den Personalgang, den Personalflur, das Eventbüro, die Öffnungen, den Tisch, die Keycard, die Kameradaten sowie die östliche Dachfläche und die Kuppel. Neue Daten vom Repository-Stamm mit `node fps/tools/level.cjs` erzeugen. Das Spiel liest die mitgelieferte `layout.json`. Nur bei der Erzeugung und beim Datenvergleich wird Node.js benötigt.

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

Bei einer anderen Installation den Pfad zur Konsolen-EXE anpassen. Die Tests vergleichen den Planexport und prüfen Tür, Einklemmschutz, Bewegung und Sprungsteuerung. Beide Solorouten laufen mit Bewegungseingaben vom Start bis zum Treffpunkt. Weitere Szenarien starten an gezielten Testpositionen. Die Koop-Probe umfasst zwei Prozesse auf Loopback, die Ablenkung, die Entnahme und das gemeinsame Ergebnis. Doppelzugriff und Verlust des Trägers werden separat in der Hostlogik simuliert. Die Bildprüfung legt Ansichten in build ab. Tests auf mehreren PCs und zu viert stehen aus.
