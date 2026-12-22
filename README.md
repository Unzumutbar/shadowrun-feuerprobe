# Shadowrun: Feuerprobe

Spielmaterial für den Oneshot **„Feuerprobe“** (Shadowrun, Seattle 2080) mit dem Regelsystem **Runners in the Shadows** (Forged in the Dark).

Eine kleine Crew soll während einer Gala im 112-stöckigen **Meridian Spire** einen Aktenkoffer aus dem privaten Tresorgeschoss stehlen. Was sie nicht weiß: Turm, Tresor und Koffer gehören dem Drachen Veyrath, und der Auftrag ist seine Feuerprobe für die Crew.

## Charaktereditor im Browser

Im Runner-Dossier **Bearbeiten & Versionen** öffnen oder [direkt zum Editor](docs/charaktereditor.html) gehen. Der Editor läuft auch als statische Seite ohne Node.js. Die Auswahl im Dossier bestimmt Vorlage und Sprache.

- **Als neue Version speichern** legt einen eigenen Stand im Browser an. Unter **Gespeicherte Version laden** lassen sich frühere Stände öffnen und als neue Version weiterentwickeln.
- **Spielerbogen A4 öffnen** zeigt die gewählte Version. Ausrüstung und Load können für den Druck markiert werden. **Drucken / PDF speichern** öffnet den Druckdialog des Browsers.
- Die Versionen liegen im lokalen Browserspeicher der jeweiligen Website. Sie werden weder zwischen Geräten synchronisiert noch im Repository veröffentlicht. Beim Löschen der Websitedaten gehen sie verloren. Für Backups, Gerätewechsel oder zur Weitergabe an Spieler JSON exportieren und im Zielbrowser importieren.

## Lokaler Charaktereditor

Unter Windows **Charaktereditor.cmd** doppelklicken. Alternativ mit Node.js 22 und installierten Projektabhängigkeiten (`npm ci`) über `npm run editor` starten und [den Editor öffnen](http://127.0.0.1:8766). Das Terminal während der Bearbeitung offen lassen. Strg+C beendet den lokalen Server. Für die PDF-Erzeugung wird Edge oder Chrome benötigt.

1. Eine deutsche oder englische Vorlage oder einen gespeicherten Stand auswählen.
2. Texte, Actions, Edge und Ausrüstung anpassen. Die Vorschau zeigt die Druckseite. Bei Platzproblemen Texte kürzen oder optionale Abschnitte ausblenden.
3. **Speichern & PDF erstellen** legt im Ordner `Charaktere/` eine neue JSON-Datei und ein A4-PDF an. Der Ordner wird von Git ignoriert. Alte Versionen und die veröffentlichten Bögen bleiben erhalten.
4. Über **JSON exportieren** lässt sich auch ein unfertiger Entwurf sichern. Beim externen Bearbeiten die Feldnamen, Datentypen und Anzahl der Listeneinträge beibehalten. Texte sind reiner Text ohne HTML. **JSON importieren** öffnet die Datei als Entwurf. Anschließend speichern, um die PDF zu erzeugen.

Die beiden Sprachen werden unabhängig bearbeitet. Die gespeicherten Charaktere enthalten die Bogenwerte, keine laufenden Spielmarkierungen wie verbrauchtes Edge oder abgehakte Ausrüstung.

## Inhalt

| Ordner | Inhalt |
|---|---|
| `docs/index.html` | Startseite (DE/EN), gegliedert nach Zweck: *Vorbereiten* (SL), *Am Tisch*, *Austeilen & Drucken*, dazu „Wo finde ich was?“ mit Direktlinks. Quelle in `src/start/`. |
| Navigationsleiste und Suche | Jede Seite in `docs/` hat oben dieselbe Leiste (Run, Leitfaden, Pläne 2D/3D, Dossiers/Bögen, Cheat-Sheets, Drucken; SL-Inhalte markiert) mit Suche über alles: Orte auf den Plänen, Wege, Kapitel, Personen, Runner, Regeln und den Run-Text (`Strg+K` oder `/`). Die Leiste folgt der Sprache der Seite und gibt sie an alle Links weiter. Quelle in `src/shared/`; `build.js` setzt sie ein (nicht in `docs/artifact/`) und erzeugt den Suchindex `docs/search-index.js` aus den Daten, geladen wird er erst beim ersten Suchen. |
| `docs/drucken.html` | Druckseite: SL-Mappe und Spielerpaket als je eine Gesamt-PDF, darunter jedes Teil einzeln zum Abhaken (Seitenzahl, Hoch/Quer, empfohlene Exemplare), Einzelbögen und Drucktipps. Was in welcher Mappe steckt, steht in `src/drucken/k0_mappen.js` (gilt auch für `tools/make-pdf.js`). |
| `oneshot/` | Das Abenteuer als Markdown: Briefing, Gala, Tresorgeschoss, Alert Clock, Enthüllung, Payoff. `build.js` rendert daraus `docs/feuerprobe-oneshot.html` (Renderer in `tools/md2html.js`). |
| `docs/meridian-spire-plaene.html` | Interaktive Pläne: Schnitt, Tiefgarage P2, Ebene 111 (Gala), Ebene 112 (Lounge & Suite), Dach, Ebene 110 (Tresorgeschoss). SL-/Spieleransicht, Wege-Overlay, nummerierte Orte mit SL-Notizen, Deutsch/Englisch. Die Druckansicht liefert SL-Pläne (Kartenblatt plus Notizblatt je Ebene) oder Spielerpläne (nur Kartenblatt), A4 quer. |
| `docs/meridian-spire-3d.html` | 3-D-Ansicht von Tiefgarage P2, Ebene 111, Ebene 112, Dach und Ebene 110, gebaut aus denselben Plandaten. Die Turmebenen 110, 111, 112 und Dach stehen in 4 m Geschosshöhe übereinander (die Tiefgarage für sich): Von außen sieht man die gewählte Ebene und alles darunter, beim Begehen den ganzen Turm, sodass man durch Atrium, Lufträume, Treppenöffnungen und Glasdächer nach oben und unten schauen kann. Was der Grundriss nicht hergibt (Glasräume, Lufträume außerhalb der Fassade, Rampe, Glaspyramide), steht je Ebene in `EXTRA3D` in `src/plan3d/d3_app.js`. Drehen, zoomen, begehen (Ich-Perspektive mit W/A/S/D oder Steuerkreuz, Wände und Geländer halten auf, Minikarte, Vollbild, Kamera-Warnung mit Alert-Zähler, Ortsnotizen, Position als Link teilen (`?level=111&pos=520,540&dir=90&walk=1&view=player`); Treppen, Aufzüge, Schächte, Leiter und Gondel führen auf die anderen Ebenen, Liste `LINKS` in `src/plan3d/d3_app.js`). Treppen zeigen ihre Richtung: aufwärts steigen die Stufen über den Boden, abwärts führen sie durch eine Bodenöffnung mit Geländer hinab; am Antritt steht „↑ 112“ bzw. „↓ 111“, Treppenhäuser mit beidem sind in zwei Läufe geteilt. Schaltbar: Patrouillen (Kade, Wache, Venn, Rollbot; `PATROLS`, Zeit gerafft) und Nachtmodus mit Gewitter. Reader- und Tresortüren sind in der Spieleransicht verriegelt, bis die SL sie per Klick öffnet, Wandhöhe in drei Stufen, SL-/Spieleransicht, Wege, anklickbare Orte, Deutsch/Englisch. Three.js kommt vom CDN, die Seite braucht also eine Internetverbindung. |
| `docs/feuerprobe-runner.html` | Acht vorgefertigte Runner mit Werten, Fähigkeiten, Ausrüstung, Kontakten, Spieltipps für den Turm und Welt-Einblicken. Klickbare Edge-, Harm- und Load-Tracker. Mit SL-Notizen. |
| `docs/feuerprobe-runner-bogen.html` | Dieselben Runner als Spielerbögen zum Austeilen: ein Runner pro A4, ohne SL-Notizen, mit Schreiblinien für Straßenname, Name und Pronomen sowie Kästchen für Edge, Harm, Karma, Load und Nuyen. |
| `docs/feuerprobe-leitfaden.html` | SL-Leitfaden: führt Schritt für Schritt durch den Run (Einstieg, Johnson, Recherche, Zugang, Party, Ebene 110, Tresor und Koffer, Flucht, Enthüllung, Payoff), dazu Werkzeuge und Schnellreferenz. Kurzbiographien von Mr. Johnson (zwei Varianten zur Wahl: erfahrener elfischer Profi oder Rookie-Fixer, den Veyrath ebenfalls prüft), Dr. Venn, Kade (Mensch oder Troll) und Veyrath mit Porträts (Dateien in `src/leitfaden/img/`, Dateiname = NPC-id, von `build.js` eingebettet; Veyrath im Breitformat). Per Klick lässt sich ein eigenes Bild einsetzen, das nur im Browser bleibt; „entfernen“ stellt das mitgelieferte Porträt wieder her. Klickbare Alert Clock, Payoff-Rechner, abhakbare Kapitel, Deutsch/Englisch, Druckansicht A4. |
| `docs/feuerprobe-regeln.html` | Cheat-Sheets, je Sheet eine A4-Seite. Für Spieler:innen: Grundregeln, Welche Action?, Kampf, Magie, Matrix/Technik/Alert. Für die SL: Würfe leiten, Kampf & Gegner (Wachen, Kade, Drohnen, Watcher), Magie im Turm, Alert/Matrix/Payoff. Umschalter Alle/Spieler/SL und DE/EN; gedruckt wird die aktuelle Auswahl. |
| `docs/pdf/de/`, `docs/pdf/en/` | Fertige PDFs: **Gesamt-PDFs** `sl-mappe.pdf` / `gm-binder.pdf` (Deckblatt mit Inhalt, Leitfaden, SL-Pläne, SL-Cheat-Sheets, Runner-Dossiers, auf Deutsch auch der Run-Text; Lesezeichen und Seitenzahlen) und `spielerpaket.pdf` / `player-pack.pdf` (Spieler-Cheat-Sheets, Spielerpläne, alle Bögen); dazu einzeln Leitfaden (`leitfaden.pdf` / `gm-guide.pdf`), Dossiers mit SL-Notizen (`runner-dossiers.pdf`), Run-Text (`feuerprobe-run.pdf`, nur Deutsch), Spielerbögen (`feuerprobe-runner-alle.pdf` und `bogen-<runner>.pdf`; englisch `feuerprobe-runners-all.pdf`, `sheet-<runner>.pdf`) sowie die Pläne als SL-Version (`plaene-sl.pdf` / `plans-gm.pdf`) und Spielerversion (`plaene-spieler.pdf` / `plans-players.pdf`) und die Cheat-Sheets (`cheatsheets-spieler.pdf`, `cheatsheets-sl.pdf` / `cheatsheets-players.pdf`, `cheatsheets-gm.pdf`). |
| `docs/artifact/` | Dieselben Seiten als Fragment ohne `<html>`-Gerüst, wie claude.ai-Artifacts sie erwarten. |
| `src/` | Quellteile aller Seiten (Stylesheet, Gerüst, Renderer, Daten pro Ebene, pro Runner bzw. pro Sprache beim Leitfaden). |
| `build.js` | Fügt die Quellteile zu den Seiten in `docs/` zusammen. |

## Online

Der Ordner `docs/` ist eine fertige statische Website. Für GitHub Pages in den Repo-Einstellungen unter *Pages* die Quelle `main` mit Ordner `/docs` wählen; die Seite erscheint dann unter `https://unzumutbar.github.io/shadowrun-feuerprobe/`. Die leere Datei `docs/.nojekyll` sorgt dafür, dass GitHub die Dateien unverändert ausliefert. Wer den Link hat, kann auch die SL-Ansichten einschalten; Spieler:innen bekommen besser nur die Spielerbögen und Spieler-PDFs.

## Benutzen

Die fertigen Seiten in `docs/` lassen sich direkt im Browser öffnen, brauchen keinen Server und funktionieren offline (nur die Schriften kommen von Google Fonts). Am einfachsten druckt man über `docs/drucken.html`: SL-Mappe und Spielerpaket als je eine fertige PDF. Wer aus den Seiten selbst druckt, nimmt die Druckfunktion des Browsers: Die Pläne liegen je Ebene auf einer A4-Querseite, die Runner je Figur auf ein bis zwei Seiten.

Nach Änderungen an den Quellteilen (auch an `src/start/`, `src/drucken/`, `src/shared/`):

```bash
node build.js
```

Wer die Seiten über einen lokalen Server ansehen möchte (zum Beispiel für die Browser-Vorschau in Claude Code):

```bash
node tools/serve.js
```

Die Runner sind bewusst ohne Vornamen und Geschlecht geschrieben: Der große Titel ist nur der Straßenname, Name und Pronomen tragen die Spielenden oben im Bogen selbst ein. Auf den Spielerbögen ist auch der Straßenname eine Schreiblinie; der Vorschlag steht klein daneben.

Der Abschnitt „So glänzt du im Meridian Spire“ (Spieltipps je Runner) ist auf Dossiers und Spielerbögen standardmäßig ausgeblendet. Oben lässt er sich per Schalter einblenden (die Wahl merkt sich der Browser), per URL mit `?shine=1`. Die fertigen PDFs enthalten ihn nicht.

**Deutsch und Englisch.** Pläne, Dossiers, Spielerbögen und Leitfaden haben oben einen Umschalter DE/EN. Bei den Plänen liegen die kurzen Beschriftungen als Wörterbuch in `src/plaene/p11_en_dict.js` (deutscher Text → englischer Text; fehlt ein Eintrag, bleibt der deutsche Text stehen), die langen Texte nach Ebene und Nummer in `p12`–`p14`. Bei Dossiers und Spielerbögen sind die deutschen Texte sind die Basis (`r3_data_a.js`, `r4_data_b.js`), die englischen liegen als Übersetzungsschicht daneben (`r3b_en_a.js`, `r4b_en_b.js`) und werden beim Umschalten über die Basis gelegt. Der Leitfaden hält beide Sprachen vollständig in `src/leitfaden/l3_de.js` und `l4_en.js`. Wer eine Datei direkt öffnet, kann die Sprache auch per `?lang=en` vorgeben; so erzeugt auch `tools/make-pdf.js` die englischen PDFs.

**Direktlinks.** Die Seiten verstehen Adressen, die auf eine Stelle zeigen; Leitfaden, Startseite und Suche nutzen sie:

| Adresse | zeigt |
|---|---|
| `meridian-spire-plaene.html?level=110&spot=3` | Ebene 110, Ort 3 hervorgehoben (die gewählte Ebene steht beim Umschalten in der Adresse) |
| `meridian-spire-3d.html?level=111&spot=2` | 3-D-Ansicht, Ort 2 ausgewählt; außerdem `pos`, `dir`, `walk`, `view` (siehe oben) |
| `feuerprobe-leitfaden.html#party`, `#npc-kade`, `#alertPanel` | Kapitel, Person, Alert Clock |
| `feuerprobe-runner.html#ravn`, `feuerprobe-runner-bogen.html#ravn` | Dossier bzw. Bogen eines Runners (beide verlinken aufeinander) |
| `feuerprobe-regeln.html?aud=all#kampf` | ein Cheat-Sheet |

Jedes Leitfaden-Kapitel hat unter der Überschrift eine Zeile „Dazu“ mit den passenden Planebenen (2D/3D), Cheat-Sheets und Personen (Tabelle `XREF` in `src/leitfaden/l5_app.js`); jeder Ort in der 2D-Ortsliste springt per „3D“ in die 3-D-Ansicht.

**PDFs und Druckmappen** erzeugt (mit installiertem Edge oder Chrome; für die Gesamt-PDFs einmal `npm install`, das holt pdf-lib):

```bash
npm install
node tools/make-pdf.js
```

Einzelne Gruppen: `node tools/make-pdf.js plans` (Pläne), `sheets` (Cheat-Sheets), `boegen`, `guide` (Leitfaden), `dossiers`, `oneshot` (Run-Text), `mappen` (nur die Gesamt-PDFs aus den vorhandenen Teilen); kombinierbar, mit `de`/`en` auf eine Sprache beschränkt, mit Runner-ids (`de mercer ravn`) nur diese Bögen. Am Ende schreibt das Skript `docs/pdf/manifest.js` (Seitenzahl, Größe, Format) für die Druckseite. Leitfaden und Dossiers haben dafür eine Druckfassung per `?print=1` (alle Antworten aufgeklappt bzw. SL-Notizen und Spieltipps an).

Ohne PDF-Skript: `docs/feuerprobe-runner-bogen.html` im Browser öffnen, oben einen Bogen wählen und mit Strg+P drucken (A4, Hochformat, ohne Kopf- und Fußzeilen).

## Cheat-Sheets anpassen

Die Inhalte stehen als Daten in `src/regeln/g3_de.js` und `g4_en.js` (gleicher Aufbau: Sheets → Kästen → Blöcke wie Tabelle, Liste, Würfelleiste). Jedes Sheet soll gedruckt genau eine A4-Seite füllen; die Druckschrift je Sheet skaliert `PRINT_K` in `g5_app.js`. Nach Textänderungen `node build.js && node tools/fit-sheets.js` (sucht per Edge/Chrome für jedes Sheet die größte Schrift, die auf eine Seite passt, und trägt sie in `PRINT_K` ein), dann erneut `node build.js` und `node tools/make-pdf.js sheets`. Die Sheets sind gegen das Regelwerk *Runners in the Shadows* abgeglichen. Wo ein Sheet vom Regelwerk abweicht oder etwas nur für diesen Oneshot festlegt (Clock-Größen der Gegner, Alert-Werte), ist das eine Empfehlung, keine offizielle Regel.

## Pläne anpassen

Jede Ebene ist eine Datei in `src/plaene/` (`p4_111.js`, `p5_112.js`, `p6_dach.js`, `p7_110.js`, `p8_garage.js`, `p9_schnitt.js`). Räume, Türen, Möbel, Sensoren, Personen, Wege und Marker sind Daten in Metern (1 Einheit = 1 m, Plattenmaß 46 × 34 m). Einträge mit `gm:true` erscheinen nur in der SL-Ansicht. Der Renderer in `p3_render.js` zeichnet daraus das SVG.

## Runner anpassen

Die Figuren stehen in `src/runner/r3_data_a.js` und `r4_data_b.js`. Jede Figur hat 7 Action-Punkte (maximal 2 pro Action), eine Startfähigkeit (Erwachte zusätzlich ihre Pflichtfähigkeit), Gegenstände mit Load und eine SL-Notiz.

Regelstand ist Runners in the Shadows 0.998: Attribute Intuition, Body, Willpower; Actions Engineer, Interface, Stalk, Survey / Fight, Finesse, Prowl, Wreck / Command, Consort, Influence, Study; Edge 9; Load 3/5/6. Die drei festen Playbook-Startpunkte sind nach den Blades-Vorbildern verteilt; weichen sie vom Playbook-Bogen ab, verschiebt man einen freien Punkt.

## Hinweis

Fan-Material für den privaten Spieltisch. *Runners in the Shadows* ist ein Spiel von Mark Cleveland Massengale, *Shadowrun* eine Marke von The Topps Company / Catalyst Game Labs. Meridian Spire, Vesperline Collections, Veyrath, Dr. Amara Venn, Dorian Kade und alle Runner sind Eigenkreationen für diesen Oneshot.

## Spieler-Tablet am Spieltisch

Die [Tablet-Ansicht](docs/meridian-spire-tablet.html) und die [SL-Codewörter](docs/meridian-spire-codes.html) sind über den 3D-Plan erreichbar. Öffne den Tablet-Link direkt auf dem Spielgerät und die Codewortliste auf einem separaten Gerät. Für Three.js braucht der Browser Netzwerkzugriff und WebGL. Die Codeprüfung benötigt HTTPS oder localhost.

Der Sammelcode öffnet nur P2, 111, 112 und Dach. Für 110, Wege, Patrouillen, Kameras, Sichtfelder, Admin und Beenden gelten eigene Codes. „Code eingeben“ und gesperrte Schaltflächen öffnen dieselbe Eingabe. Freigaben gelten bis zum Neuladen oder Beenden. Ein Tipp auf eine Nummer oder einen Wegbuchstaben öffnet die Beschreibung. Bei überlappenden Markern hilft das Auswahlmenü.

Unter **Security → Sicherheitszustand** wählt die Spielleitung zwischen Normalbetrieb, erhöhter Aufmerksamkeit, Alarm, Lockdown und Stromausfall. Die Auswahl ist auch im Vollbild und während der Fahrten verfügbar. Auf dem Tablet braucht sie aktiven Adminzugriff. Der Entdeckungszähler löst keinen Wechsel aus. Im Lockdown markieren Schlösser die verriegelten Sicherheitstüren der aktiven Etage. Manuell geöffnete Türen bleiben offen. Bei Lockdown und Stromausfall pausieren die Galaeffekte. Die Einstellung gilt lokal. Tablet-QR-Code und Offline-Kopie übernehmen den Zustand beim Teilen, spätere Änderungen werden nicht live übertragen.

Unter „Security“ lassen sich Kameras, Sichtfelder, Patrouillen und Wege im normalen Fenster und im Vollbild schalten. Die Spielleitung sieht zunächst Kameras ohne Sichtfelder. Auf dem Spieler-Tablet braucht die Crew den Kameracode für die Standorte und zusätzlich den Sichtfeldcode für die Kegel. Ausgeblendete Sichtfelder lösen beim Begehen keinen Kameraalarm aus. Bewegungsmelder und Patrouillen bleiben davon unabhängig. „Grafik“ enthält Wandhöhe, Beschriftung, Qualität, Nachtmodus und Umgebungseffekte.

„Gäste und Personal anzeigen“ ist in beiden Ansichten unter „Security“ ohne Code verfügbar. Ausgeschaltet blendet der Schalter Gäste und Servicepersonal aus. Sicherheitskräfte und die freigegebenen Positionen von Dr. Venn bleiben sichtbar. QR-Code und Offline-Datei übernehmen die Einstellung.

„Lebendige Gala“ steuert die zusätzlichen Szenen im Salon auf 111 und auf der Sky-Terrasse auf 112. Ohne Gala bleiben die statischen Gäste sichtbar. „Umgebungseffekte“ unter „Grafik“ steuert auch das Blitzlicht des Fotografen und das Schwanken des Korbs.

„Security“ → „Gondelfahrt“ öffnet die Wartungsgondel an der Ostfassade. Auf dem Tablet muss das Dach oder die 110 freigegeben sein. Die Regler bewegen den Korb seitlich und in der Höhe. „Halt“ stoppt ihn, „Dach“, „110“ und „EG“ fahren die Stationen an. Das EG ist ein Außenhalt auf Straßenniveau. Ziehen schwenkt den Blick, „Außen“ und „Korb“ wechseln die Perspektive. „Zurück“ verlässt die Ansicht, „Aussteigen“ öffnet die angedockte Etage, sofern freigegeben. Beim Begehen startet der Etagenwechsel am Einstieg die Fahrt. Die Spielleitung kann die Gondel im Security-Menü auch von außen steuern und verriegeln. Position und Sperre gelten lokal bis zum Neuladen.

Der SL-Vollzugriffscode öffnet alle fünf Etagen und aktiviert Admin, Wege, Patrouillen, Kameras und Sichtfelder. Diese Freigaben werden auch per Sitzungs-QR und Offline-Datei weitergegeben. Der Code zum Beenden bleibt separat.

Die Codewörter dienen als Spielmechanik. Die Website ist statisch und enthält auch die SL-Daten. Für eine verbindliche Sperre des Tablets muss der Kioskmodus des Geräts auch die Browsernavigation einschränken.

Codewörter in `src/plan3d/build-tablet.js` ändern und mit `node build.js` beide Seiten erzeugen. Geometrie, Orts- und Routentexte kommen weiterhin aus `src/plaene`, das 3D-Rendering aus `src/plan3d/d3_app.js`.
