# Plan: Look, Third Person, HUD, Drohnen und Veyrath

Stand 30.12.2026, **alle 17 Etappen und dein Easter Egg sind gebaut**, ebenso alle Markierungen bis Nummer 68. Zuletzt kamen Laufschrift, Personenscanner, Sicherheitspersonal und ein zweiter Aufzug in die Lobby und Kisten in den Personalgang auf 111. Sie stehen als achte Runde bei Etappe 9. Bastion ist jetzt ein Troll in voller Größe, und Kessel sieht die Welt aus Zwergenhöhe, siehe Etappe 6. Hinter der Tür auf 66 liegt Nonicas Schneiderei, beschrieben im Abschnitt „Easter Egg“. Alle Gespräche lassen sich auch mit der Maus führen, das steht bei Etappe 17. Die von außen verspiegelten Fenster sind auf deinen Wunsch wieder entfernt. Was noch fehlt, könnt nur ihr prüfen: der Spieltest zum Balancing, die Mischung mit Kopfhörern, die erste Steam-Runde mit deinem Bruder und der Test auf vier PCs, mit dem M6 beginnt. Eine Liste dafür steht am Ende von Etappe 16. Die Wünsche, die während Etappe 6 dazukamen, sind seit dem Start von Etappe 7 in die Reihenfolge eingeplant. Mit Etappe 9 kamen Springen, das echte Treppenhaus und das Balancing dazu, nach Etappe 14 die Runden über Steam. Neu geplant und noch nicht gebaut ist das Hauptmenü in mehreren Stufen, der Abschnitt steht vor den Risiken.

## Deine Wünsche und wo sie landen

| Wunsch | Etappe |
|---|---|
| Third-Person-Ansicht | 2 |
| Eigener Körper beim Blick nach unten in First Person | 3 |
| Grafische Updates | 1, 8 |
| HUD mit Schleichanzeige, Sichtbarkeit, Entdeckung | 4, neu gezeichnet in 17 |
| Skulpturen, Kunstwerke, Möbel | 8 |
| Objekte auf einen Blick erkennbar, zum Beispiel Badewanne, Dusche, Toilette, Bett und Herd | 8 |
| Spiegel, Wanddeko und eine leichte Reflexion im Glasaufzug | 8 |
| Möbel, Kunst und Räume im Stil von Cyberpunk und Shadowrun | 8 |
| Tieferer Pool mit einer Cocktailbar im Wasser | 8 |
| Eigene Modelle für Dr. Amara Venn und Kade, Kade zufällig als Mensch oder Troll | 6 |
| Licht, Klang, Atmosphäre | 1 (Licht), 10 (Klang, Wetter, Stadt) |
| Wachdrohnen bei Alarm, fliegend und am Boden | 5 |
| Interaktion: Lichtschalter, Drohnen hacken und mehr | 4, 5, 8, 9, 10 |
| Größere Räume | 7 |
| Patronenhülsen, Einschusslöcher, Funken, brechendes Glas, Rauchgranate, Sprengstoff | 9 |
| Stellen und Bereiche im Spiel markieren, um Räume gezielt zu korrigieren | 9, Korrekturen jederzeit |
| Kellner und spielendes Hologramm-Orchester | 10 |
| Veyrath erscheint je nach Fluchtweg | 11 |
| Springen | 12 |
| Treppenhaus über alle Etagen, mit Abkürzung, angedeuteten Türen und einem Easter Egg | 13 |
| Easter Egg auf 66: Nonicas Schneiderei in Vinsalt mit Kostümen zum Anziehen, Schätzen, Rotzfratz’ Höhle und Hinterhof | Easter Egg |
| Betäubungsimpuls ist zu stark, Balancing | 14 |
| Multiplayer über Steam mit dem Trick über „Spacewar“ | 15 |
| Kade greift bei Alarm ein | Markierung 29, steht bei Etappe 9 |
| Anzeige weniger voll und atmosphärischer | 17 |
| Eine Aufgabe für den leeren Raum auf 112: Klimazentrale und Versteck der Crew | 17 |
| Zerschossene Feuerlöscher stoßen Rauch aus | 17 |
| Außenfenster von außen verspiegelt, ohne Wintergarten und Kuppel | 17, auf deinen Wunsch wieder entfernt |
| Alle Stopps der Seilwinde auf einen Blick, mit Maus und Tastatur wählbar | 13, nachgerüstet am 29.12.2026 |
| Alle Gespräche und Auswahllisten zusätzlich mit der Maus bedienbar | 17, nachgerüstet am 29.12.2026 |
| Hochsicherheit auf 110 und Penthouse ab 111 im Treppenhaus erkennbar | Markierung 41, steht bei Etappe 9 |
| Prachtvoller Eingang im Erdgeschoss mit Blick die Fassade hinauf | Markierung 59, steht bei Etappe 9 |
| Lobby mit Laufschrift, Personenscanner, elegantem Sicherheitspersonal und einem Aufzug für Bewohner | Markierungen 66 und 68, stehen bei Etappe 9 |
| Sicherheitskarten, Einbruchswerkzeug und Kleidung zum Mitnehmen | Markierungen 54 und 56, stehen bei Etappe 9 |
| Bastion in Trollgröße, Kessel mit der Augenhöhe eines Zwergs | 6, nachgerüstet am 30.12.2026 |
| Hauptmenü in mehreren Stufen mit Vorschau der ganzen Crew | Hauptmenü, geplant |

## Was schon geprüft ist

Alles wurde neben dem Spiel ausprobiert, ohne es zu ändern, bis auf den Spiegeltest am Stand vor Etappe 1. Die Entwurfsbilder und Testwerkzeuge liegen lokal in `fps/build/entwurf`. Der Ordner wird nicht eingecheckt. Die Baupläne der Figuren liegen seit Etappe 6 in `fps/tools/people`, der Entwurf für Veyrath in `fps/tools/entwurf`. Beide Ordner gehören mit ins Repo.

| Frage | Ergebnis |
|---|---|
| Passt der Stil der Porträts zum Spiel? | Ja. Tuschelinien, Schraffur und Neonlicht funktionieren mit den vorhandenen Räumen, auch bei Glas und Schildern. |
| Ist Platz für eine Schulterkamera? | Ja. An 8.648 begehbaren Stellen auf P2, 110, 111, 112 und dem Dach hat sie meist die vollen 2,40 m. Eng wird es im Serverraum (35 % der Blickrichtungen unter 1 m), im Personalflur (33 %) und im Eventbüro (24 %). |
| Lassen sich Venn, beide Kades und Veyrath per Code bauen? | Ja, alle vier sind im Prototyp erkennbar. Je Figur bleiben 20.000 bis 32.000 Dreiecke und höchstens 0,8 MB. Bei beiden Kades ist aus vier Metern kaum ein Unterschied zum vollen Modell zu sehen. Blender oder gekaufte Modelle sind nicht nötig. |
| Passt Kade als Troll auf seine Runde? | Ja, mit drei angepassten Wegpunkten. Der Weg hat dann überall mindestens 3,20 m Höhe und nach jeder Seite 0,92 m Platz. Der Troll misst mit Hörnern 2,63 m und an den Schultern 1,26 m. Aus seiner Augenhöhe sieht er dieselben Stellen wie der Mensch. |
| Finden Drohnen ihren Weg? | Ja. Die Wegnetze für fünf Etagen entstehen beim Start in 0,15 s, ein Weg kostet 0,1 bis 0,2 ms. Türen und Treppen verbindet seit Etappe 5 ein gemeinsames Netz. |
| Sind Spiegel und eine Reflexion im Glasaufzug möglich? | Ja, beides ist am Stand nach Etappe 1 ausprobiert. Der Spiegel zeigt den Raum, die Mitspieler und die eigene Figur. In den Scheiben des Aufzugs spiegeln sich Kabine und Fahrgäste, die Stadt bleibt dahinter sichtbar. Ein Spiegel kostet pro Bild knapp 2 ms auf der RTX 4080 in Hoch und knapp 7 ms auf der Prozessorgrafik in Sparsam. Die Reflexion im Aufzug kostet dort 1,2 und 1,5 ms, weil dafür nur Kabine und Fahrgäste noch einmal gezeichnet werden. |
| Kann das Treppenhaus wirklich über 110 Etagen gehen? | Ja, seit Etappe 13 tut es das. Zwischen 111 und EG liegen 444 m, das sind 111 Stockwerke zu je 4 m. Zeiten und Kosten stehen dort. |
| Gibt es schon hell und dunkel? | Vor dem Umbau nur teilweise: 223 Lampen leuchteten, keine warf Schatten, und für Wachen spielte Licht keine Rolle. Das haben Etappe 1 und 4 geändert. |

Grafikkosten pro Bild bei etwa 1920 × 1080, nach Etappe 1 an zwölf Orten gemessen:

| | RTX 4080 | Prozessorgrafik des Ryzen 7 7700X |
|---|---|---|
| Vor Etappe 1 | 0,3 bis 0,9 ms | 17 bis 38 ms |
| Neuer Stil, Stufe Sparsam | 0,3 bis 0,6 ms | 14 bis 25 ms |
| Neuer Stil, Stufe Mittel | 0,7 bis 1,9 ms | im Entwurf 59 bis 71 ms |
| Neuer Stil, Stufe Hoch | 0,9 bis 2,6 ms | im Entwurf 92 bis 104 ms |

Ohne Qualitätsstufen wäre der neue Stil auf schwachen Geräten also unspielbar. Die Stufe Sparsam rechnet mit 70 % der Auflösung je Seite und ohne Schatten. Damit läuft er dort an jedem gemessenen Ort schneller als das alte Bild, wirkt aber etwas weicher. Das Referenzgerät mit Ryzen 7 5825U ist noch nicht gemessen.

Die Schulterkamera zeigt mehr vom Raum und dazu die eigene Figur. An denselben zwölf Orten braucht sie auf der RTX 4080 in Hoch 1,0 bis 2,4 ms, auf der Prozessorgrafik in Sparsam 15 bis 29 ms. Im Schnitt sind das 0,2 und 1,2 ms mehr als in der Ego-Sicht. Am teuersten ist die Lounge auf 112 mit ihren Glasscheiben.

## Entscheidungen

1. **Stil, entschieden am 28.12.2026:** Mit dem Start von Etappe 1 gilt der gezeichnete Neon-Look wie in den Porträts. Ein realistischer Look bräuchte fremde Modelle und Texturen und deutlich mehr Grafikleistung.
2. **Kade, entschieden am 28.12.2026:** Es gibt ihn als Mensch und als Troll, und jeder Run wählt zufällig eine der beiden Varianten. Der Mensch ist deutlich bulliger als im ersten Entwurf. Beide Entwürfe sind abgenommen, das Bild dazu ist `fps/tools/entwurf/kade_varianten.webp`.
3. **Easter Egg, entschieden am 29. und 30.12.2026:** Es liegt auf Etage 66 und wird die Schneiderei deiner DSA-Heldin Nonica Brigonetti in Vinsalt. Diese Räume sehen mit Absicht nicht nach Cyberpunk aus. Gebaut sind sie seit dem 30.12.2026.
4. **Anzeige, entschieden am 29.12.2026:** Du willst alle neun Vorschläge aus Etappe 17.
5. **Leerer Raum auf 112, entschieden am 29.12.2026:** eine Kombination aus Klimazentrale und Versteck der Crew.
6. **Verspiegelte Außenfenster, entschieden am 29.12.2026:** Nein. Sie waren gebaut, haben dir aber nicht gefallen. Die Fenster bleiben von beiden Seiten klar.

## Reihenfolge

| Nr. | Etappe | Danach spielbar | Braucht | Aufwand |
|---|---|---|---|---|
| 1 | Look und Qualitätsstufen | das ganze Spiel im neuen Stil | – | **fertig** |
| 2 | Third Person | Schulterkamera mit Zielen und Interaktion | – | **fertig** |
| 3 | Eigener Körper in First Person | beim Blick nach unten Rumpf, Beine und Füße des eigenen Runners | – | **fertig** |
| 4 | Licht, Wahrnehmung und HUD | Schleichen im Dunkeln, Lichtschalter, neue Anzeige | – | **fertig** |
| 5 | Drohnen und freie Verfolgung | Drohnen bei Alarm, Hacken, Wachen verfolgen frei | – | **fertig** |
| 6 | Figuren | Venn, beide Kades, Runner, Wachen und Gäste als echte Modelle | – | **fertig** |
| 7 | Mehr Raum | das Gebäude wirkt 1,25-mal so groß, die engsten Stellen sind breiter | – | **fertig** |
| 8 | Kunst, Möbel und Räume | eigene Exponate mit AR-Tafeln, erkennbare Möbel und Bäder, Spiegel und Wanddeko, Bühne, Bar und Buffet, tiefer Pool mit Cocktailbar | – | **fertig** |
| 9 | Treffer und Zerstörung | Hülsen, Einschusslöcher, Funken, brechendes Glas, Rauchgranate, Sprengladung, Markieren mit M | – | **fertig** |
| 10 | Gala, Klang und Atmosphäre | Kellner, Servicedrohnen, Hologramm-Quartett, Musik, Raumklang, Alarmstimmung, lebendige Stadt | 9 | **fertig** |
| 11 | Veyrath | eigener Auftritt bei jeder Flucht, dazu Skycab-Flug und Van-Fahrt | – | **fertig** |
| 12 | Springen | Sprung mit der Leertaste, über Tresen, Sofas und Brüstungen hinweg | – | **fertig** |
| 13 | Echtes Treppenhaus | alle Etagen vom Dach bis P2, Seilwinde als Abkürzung, Etage 66 für dein Easter Egg | 12 | **fertig** |
| 14 | Balancing | Impuls mit vier Ladungen, langsame Notöffnung, alle Werte in einer Datei und in `balance.txt` änderbar | alle davor | **gebaut**, Feinschliff nach deinem Spieltest |
| 15 | Multiplayer über Steam | Runden übers Internet mit Freundesliste, Einladung oder Code | – | **gebaut**, der Test zwischen zwei Konten steht aus |
| 16 | Abschluss | Anzeige und Lautstärken aufgeräumt, fertiges Gesamtpaket | alle | **gebaut**, eure Prüfungen stehen aus |
| 17 | Ruhigere Anzeige und Klimazentrale | Anzeige als AR-Linse, Nebel und Kaltluft vom Pult auf 112, ein Fund der Crew pro Run, Rauch aus zerschossenen Feuerlöschern | – | **gebaut**, dein Eindruck steht aus |
| Easter Egg | Nonicas Schneiderei auf 66 | sechs Kostüme zum Anziehen, Balestrina und Rapier, Nonicas Schätze, Rotzfratz’ Höhle und ein Hof unter Sternen | 13 | **gebaut**, dein Eindruck steht aus |
| Hauptmenü | Seiten statt Kästen | Versteck mit Blick auf den Turm, Crew und Ausrüstung live, Missionsseite, gemeinsame Rückkehr nach dem Run | 15 | **geplant**, rund 4 h, wartet auf dein Ja |

**Warum so:** Die Größe muss vor den Möbeln feststehen, sonst baue ich sie zweimal. Glas und Einrichtung müssen stehen, bevor sie zerbrechen können. Der Klang kommt danach, damit Scherben und Explosion gleich mitklingen. Springen kommt vor dem Treppenhaus, weil Geländer und Schacht dafür passen müssen. Das Balancing steht fast am Ende, denn jede neue Fähigkeit verschiebt das Gleichgewicht.

Der Aufwand ist meine reine Arbeitszeit: Etappe 1 brauchte knapp eine Stunde, Etappe 2 gut eine, Etappe 3 eine Dreiviertelstunde, Etappe 4 knapp eine Stunde, Etappe 5 anderthalb, Etappe 6 gut anderthalb, Etappe 7 gut eine halbe, Etappe 8 samt Pool rund zwei, Etappe 9 samt Markierungen eine, Etappe 10 rund anderthalb, Etappe 11 samt Markierungen knapp zwei, Etappe 12 eine gute, Etappe 13 eineinviertel, Etappe 14 und Etappe 15 je gut eine, Etappe 16 rund eine, Etappe 17 knapp anderthalb, das Easter Egg gut vier. Geschätzt waren für die ersten vierzehn 14 bis 22 Stunden, gebraucht habe ich dafür rund siebzehn.

Jede Etappe endet gleich: automatische Tests bestanden, Bilder zur Ansicht, neue EXE, README ergänzt. Dann spielst du sie an, bevor die nächste beginnt. Beim Bauen laufen nur die Tests, die zur Änderung gehören, die ganze Reihe einmal am Ende.

**Sicherung:** Der Stand vor Etappe 1 liegt als Archiv in `fps/build/sicherung`. Der Ordner wird nicht eingecheckt.

---

## Etappe 1 · Look und Qualitätsstufen (fertig am 28.12.2026)

- **Zeichenstil:** Tuschelinien an Kanten, Schraffur in dunklen Flächen, leuchtende Neonstreifen, dunklere Grundstimmung mit Magenta, Türkis und Gold.
- **Licht:** Die nächsten Lampen werfen Schatten. Jede Etage bekommt eine eigene Farbstimmung. Böden glänzen leicht, das Dach wirkt nass.
- **Figuren:** harte Licht- und Schattenflächen wie in den Porträts, farbiges Licht an den Rändern, gezeichneter Chrom.
- **Qualitätsstufen** Sparsam, Mittel und Hoch in den Einstellungen. Beim ersten Start wählt das Spiel selbst nach einer kurzen Messung. Dazu eine zuschaltbare Bildratenanzeige.
- **Weniger Zeichenaufrufe:** Feste Einrichtung wird je Abschnitt zusammengefasst, damit Etappe 8 Platz für mehr Details hat. Statt bis zu 2.999 Aufrufen pro Bild sind es höchstens 673 in Sparsam, 951 in Mittel und 1.219 in Hoch.

Dateien: neu `look.gd`, `ink.gdshader`, `toon.gdshader`, `room.gdshader`, `test/look.gd`; geändert `stage.gd`, `settings.gd`, `ui.gd`, `roof.gd`, `main.gd` und alle Module, die Figuren bauen.

| Bedingung | Ergebnis |
|---|---|
| Jede Etage im Vorher-Nachher-Bild geprüft | 26 Ansichten auf P2, EG, 110, 111, 112, Dach und im Treppenhaus |
| Hoch auf der RTX 4080 unter 5 ms | höchstens 2,6 ms |
| Sparsam auf der Prozessorgrafik nicht langsamer als vorher | an allen zwölf Orten schneller, höchstens 25 statt 38 ms |

## Etappe 2 · Third Person (fertig am 28.12.2026)

- **V** wechselt zwischen Ego- und Schulterkamera, **B** wechselt die Schulter. Die Wahl bleibt gespeichert. Beim Zielen rückt die Kamera heran.
- **Wände:** Die Kamera weicht nach vorn aus, rückt an Türen dichter an den Kopf oder schaut darüber hinweg. Unter etwa 0,9 m blendet sie in die Ego-Sicht. In Transportkiste, Speiseaufzug, Schacht, Kanal und beim Drohnenflug bleibt es bei der Ego-Sicht.
- **Zielen:** Das Fadenkreuz bestimmt den Zielpunkt, der Schuss geht vom Runner dorthin. Steht etwas dazwischen, zeigt das Fadenkreuz es an. Die Trefferregeln des Hosts bleiben unverändert, ebenso die Reichweiten für E.
- **Eigene Figur:** sichtbar in der Schulterkamera. In der Ego-Sicht kam der Körper mit Etappe 3 dazu.
- **Neue Haltungen:** Nachladen, Koffer tragen, Verletzte ziehen, am Boden liegen, Leiter, Seil, Fallschirm. Davon profitieren auch die Mitspieler im LAN.
- **Nebenbei geändert:** Die Rohre in den beiden Kühlräumen auf 110 sind jetzt fest, bisher lief man durch sie hindurch. Das Seil zum Privatbalkon hängt über den Händen statt an der Hüfte.

Dateien: neu `posture.gd`, `test/shoulder.gd` und `test/late.gd`; geändert vor allem `view.gd`, `main.gd`, `stage.gd`, `figure.gd`, `weapon.gd`, `hands.gd`, `reticle.gd`, `effects.gd`, `settings.gd` und `ui.gd`.

| Bedingung | Ergebnis |
|---|---|
| Beide Ansichten treffen aus gleicher Position dasselbe Ziel | 207 Zielpunkte aus der Ego-Sicht und über beide Schultern: immer dieselbe Sicherheitskraft. 27 Schalter, Türen und Personen reagieren gleich. |
| Kamera steckt an keiner begehbaren Stelle in einer Wand | kein Fall an 9.061 Stellen mit 434.928 Blickrichtungen auf P2, 110, 111, 112 und Dach. Auch in Aufzügen und Treppenhaus war in keinem Bild eine Wand. |
| Vier lokale Instanzen spielen fehlerfrei zusammen | bestanden, zwei davon in der Schulterkamera |
| Gefühl | offen, darüber entscheidet dein Spieltest |

Zwischen Serverschränken, in Ecken und mit dem Rücken zur Wand bleibt es bei der Ego-Sicht. Auf 110 betrifft das 11 % der Blickrichtungen, auf 111, 112 und P2 6 bis 7 %, auf dem Dach fast keine.

## Etappe 3 · Eigener Körper in First Person (fertig am 28.12.2026)

- **Ganzer Körper:** Wer in der Ego-Sicht nach unten blickt, sieht Brust, Gürtel, Beine und Schuhe des eigenen Runners. Es ist dieselbe Figur wie in der Schulterkamera und bei den Mitspielern, mit gleicher Kleidung und Verkleidung.
- **Bewegung:** Die Beine laufen, sprinten, schleichen, rutschen, fallen und landen mit. Beim Umsehen im Stand bleiben die Füße stehen und steigen erst nach, wenn der Blick etwa 50° zur Seite geht.
- **Neuer Gang für alle:** Ein Fuß am Boden rutscht nicht mehr, und seitwärts drehen sich die Beine in die Laufrichtung. Das sieht man auch bei Mitspielern und Sicherheitskräften.
- **Passt zur Waffe:** Mit gezogener Waffe bleibt vor der Kamera alles, wie es war, und die Arme der Figur sind ausgeblendet. Ohne Waffe sind sie zu sehen, sonst fehlten dem Körper die Arme. Kopf und ausgeblendete Arme werfen weiter Schatten. Sie fehlen nur der eigenen Kamera, damit die Spiegel aus Etappe 7 die ganze Figur zeigen.
- **Besondere Lagen:** Koffer in der Hand, Erste Hilfe, Ziehen, am Boden liegen, Leiter, Seil und Fallschirm. Beim Helfen und Ziehen senkt sich der Blick, nach einer Landung federt er kurz ein.
- Seit Etappe 6 ist der eigene Körper das Modell des gewählten Runners.
- **Nebenbei geändert:** Die Crew trägt Gürtel, Gurte und Knieschoner, und ihre Jacke ist etwas heller. Auf dunklem Boden war sie von oben kaum zu sehen. Die ganze Testreihe dauert 65 statt rund 100 Sekunden, dazu gibt es einen Schnelltest von 15 Sekunden.

Dateien: neu `test/body.gd`; geändert vor allem `figure.gd`, `view.gd`, `posture.gd` und `stage.gd`, dazu `main.gd`, `hands.gd`, `wardrobe.gd`, `ui.gd` und `test/run.ps1`.

| Bedingung | Ergebnis |
|---|---|
| Vollständiger Körper ohne Lücken in jeder Haltung | 80 Momente vom Stehen bis zum Fallschirm mit je 42 Blicken. Beim Blick nach unten sind alle erwarteten Körperteile da, Lücken an Hüfte, Knie oder Knöchel sind höchstens 17 mm groß. |
| Bei 90° bis 120° Sichtfeld ragt kein Körperteil in die Kamera | kein Teil näher als 13 cm an den Augen |
| Zielen, Treffer und Interaktion unverändert | alle bisherigen Tests bestanden, darunter 207 Zielpunkte sowie 27 Schalter, Türen und Personen |
| Gefühl | offen, darüber entscheidet dein Spieltest |

Der Körper kostet auf der RTX 4080 in Hoch 0,01 ms pro Bild und auf der Prozessorgrafik in Sparsam höchstens 0,3 ms.

## Etappe 4 · Licht, Wahrnehmung und HUD (fertig am 28.12.2026)

**Licht als Spielregel**

- **Räume:** Jede Lampe gehört zu einem von 41 Räumen. Sie sind hell, gedimmt, dunkel oder im Alarmlicht. Durch offene Türen und das Ausgabefenster fällt Licht von nebenan herein. Bild und Regeln benutzen dieselben Räume.
- **43 Lichtschalter** neben den Türen, mit E zu bedienen. Bei Stromausfall bleibt nur in Fluren, Foyer, Gala, Lounge, Skycab-Lobby und Tiefgarage warmes Notlicht, alle anderen Räume im Turm werden dunkel.
- **Bürowache:** Sie bemerkt ein ausgeschaltetes Licht in sieben Räumen, geht hin, schaltet es ein und kehrt zurück. So lange ist das Ausgabefenster unbewacht. Jeder dritte Gang kostet einen Alert-Punkt, damit sich der Trick nicht beliebig wiederholen lässt. Kade und das Eingreifteam schalten das Licht im Vorbeigehen ein.

**Eine gemeinsame Wahrnehmung**

- Bürowache, Kamera, Kade, Eingreifteam und Wächterdrohne rechnen mit derselben Sichtbarkeit aus Licht, Haltung, Bewegung, Abstand und Tarnung. Vorher hatte jeder eigene Regeln.
- Aufrecht bei normalem Licht gelten die bisherigen Sichtweiten. Dunkelheit verkürzt sie auf 40 %, helles Licht verlängert sie um 15 %.
- **Neu bei normalem Licht:** Ducken verkürzt die Sichtweite jetzt bei allen, bisher nur beim Eingreifteam. Ein Sprint verlängert sie um 15 %.

**Neues HUD** (seit Etappe 17 anders gezeichnet, die Regeln dahinter gelten weiter)

| Element | Zeigt |
|---|---|
| Schleichanzeige unten in der Mitte, seit dem 29.12.2026 nur beim Ducken | Auge mit Sichtbarkeit, darunter Lärm, dazu „Im Dunkeln“, „Halbschatten“ oder „Im Licht“ |
| Entdeckungsbögen um das Fadenkreuz | wer dich bemerkt, aus welcher Richtung und wie weit es ist |
| Alert-Uhr | sechs Segmente mit Routine, Verdacht, Alarm und Lockdown |
| Kompassband | Ziel, Mitspieler und Ausgänge mit Entfernung |
| Auftragskarte | ein kurzer Satz, Details mit Tab |
| Crew, Ausrüstung, Waffe | Zustand der Mitspieler, Q und C mit Abklingring, Munition |
| Hinweise am Objekt | „E Licht aus“ direkt am Schalter statt als Textzeile |

Farbe steht nie allein, jede Stufe hat auch eine eigene Form. Früher schrieben 15 Dateien an 182 Stellen Text ins HUD. Jetzt liefern sie nur noch Daten, gezeichnet wird allein in `hud.gd`. Ist gerade ein Entdeckungsbogen zu sehen, rückt der Hinweis zum Objekt unter das Fadenkreuz, damit sich beides nicht überdeckt.

**Nebenbei geändert:** In der Umkleide sieht das Personal im Dunkeln nur noch rund 3,6 statt 9 m weit. Breite Räume wie die Küche haben mehr Lampen. Schalter und Stromausfall haben eigene Geräusche.

Dateien: neu `lights.gd`, `senses.gd`, `guard.gd`, `hud.gd`, `gloom.gdshaderinc`, `test/stealth.gd` und `test/hud.gd`; geändert fast alle Module mit HUD-Texten, dazu `mission.gd`, `run.gd`, `stage.gd`, `ui.gd`, beide Shader und `tools/sound.cjs`.

| Bedingung | Ergebnis |
|---|---|
| Dunkel und geduckt nachweislich schwerer zu sehen als hell und laufend | bei allen fünf Beobachtern gemessen: Bürowache 2,8 statt 7,8 m, Kamera 1,1 statt 3,2 m, Kade 1,5 statt 7,5 m, Eingreifteam 2,5 statt 12,7 m, Wächterdrohne 1,1 statt 6,7 m |
| Bisherige Abläufe bei normalem Licht unverändert | alle bisherigen Tests bestanden, darunter neun vollständige Runs und die drei Koop-Strategien |
| Jede Anzeige bei 1280 × 720 und 1920 × 1080 lesbar | In fünf Bildgrößen überdeckt sich nichts, auch nicht mit eingeblendeten Details. An 6.488 Stellen passt der Auftrag in zwei Zeilen. Die kleinste Schrift misst 13 Pixel bei 720 Zeilen und knapp 20 bei 1080. |
| Gefühl | offen, darüber entscheidet dein Spieltest |

Auf der Prozessorgrafik kostet die Dunkelheit in Sparsam rund 0,5 ms pro Bild. Die RTX 4080 braucht in Hoch für Gala und Lounge 1,5 bis 1,8 ms. Die Anzeige selbst belegt den Prozessor 0,1 ms je Takt.

## Etappe 5 · Drohnen und freie Verfolgung (fertig am 28.12.2026)

| Typ | Bewegung | Aufgabe | Schwachstelle |
|---|---|---|---|
| Aufklärer | fliegt schnell | sucht, markiert für 8 s und meldet, schießt nicht | fällt nach zwei Treffern, folgt Geräuschen |
| Wächter | fliegt langsam | hält nieder, betäubt zuerst, schießt scharf nach scharfem Feuer | Sensor vorn |
| Läufer | vier Beine, nimmt Treppen | versperrt Gänge und verfolgt, betäubt aus der Nähe | Rücken, kauert nach jedem Schlag drei Sekunden |
| Raupe | Ketten, nur auf P2 | wie der Läufer, anderes Modell | Rücken, keine Treppen |

| Alert | Drohnen bei ein bis zwei Runnern | bei drei bis vier | Herkunft |
|---|---|---|---|
| 0–1 | nur der Wächter im Sensorgang | ebenso | – |
| 2–3 | ein Aufklärer prüft jeden neuen Vorfall | zwei Aufklärer | Werkstatt 110, Drohnenport auf dem Dach |
| 4–5 | dazu ein Wächter und ein Läufer oder eine Raupe | je zwei Aufklärer und Wächter, dazu ein Läufer oder eine Raupe | dazu Depot P2 und Drohnenschacht 111 |
| 6 | drei bei Solo, vier zu zweit, Nachschub alle 40 s | fünf zu dritt, sechs zu viert, Nachschub alle 40 s | alle Docks |

- **Docks:** Elf Plätze an vier Stellen. Jede Drohne kommt sichtbar von ihrer Plattform oder klappt sich vor dem Schacht in der Küche auf. Keine erscheint aus dem Nichts.
- **Wegnetz:** Drohnen und Eingreifteam gehen durch dieselben Türen und Treppen wie ihr, vom Dach bis P2. Türen öffnen sich für sie. Nur der Tresor bleibt ihnen verschlossen.
- **Hacken mit dem Cyberdeck:** blenden (15 s), abschalten (40 s) oder übernehmen (30 s). Übernommene Drohnen fliegt der Runner selbst. Aufklärer senden eine Falschmeldung, die anderen betäuben Wachen und Drohnen.
- **Weitere Mittel:** Docks am Host 110 für drei Minuten sperren, Transponder aus der Werkstatt, Verkleidung mit Nachweis, Impuls, Schüsse, Locksender, Licht aus.
- **Eingreifteam:** Es läuft seine Runde auf 111, bis jemand die Crew bemerkt. Dann verfolgt es sie durch das ganze Gebäude, sucht am letzten bekannten Ort und kehrt danach zurück. Damit ist die offene „freie Verfolgung“ aus dem README erledigt.

**Beim Testen geändert**, weil Läufer sonst Treppen und Flure auf Dauer blockierten:

- Nach jedem Schlag kauert ein Läufer drei Sekunden, so lange ist der Weg frei. Wer beim Ausholen zurückweicht, wird nicht getroffen.
- Nach einer Betäubung kann vier Sekunden lang keine Drohne erneut betäuben.
- Nur Wächter schießen scharf, und nur wenn die Crew vorher scharf geschossen hat. Das gilt auch für den Wächter im Sensorgang. Bisher verletzte er euch bei jedem Alarm. Dafür fällt er jetzt nach zwei Treffern in den Sensor statt nach drei beliebigen.

Dateien: neu `drones.gd`, `paths.gd`, `machine.gd` und `test/drones.gd`; geändert unter anderem `run.gd`, `response.gd`, `combat.gd`, `gear.gd`, `operations.gd`, `stairs.gd`, `main.gd`, `sound.gd` und `tools/sound.cjs` mit zehn neuen Klängen.

| Bedingung | Ergebnis |
|---|---|
| Jede Alert-Stufe schickt die richtigen Drohnen | für ein bis vier Runner geprüft |
| Von jedem Dock jeden Bereich erreichen | 517 Wege zwischen elf Docks und allen Räumen gefunden, ausgenommen der verschlossene Tresor |
| In zehn simulierten Minuten keine länger als fünf Sekunden fest | vier Läufe zu je 150 Sekunden mit sechs Drohnen bei Alert 6, keine steckte fest oder ging durch eine Wand |
| Vier lokale Instanzen sehen dieselben Drohnen | ja, größte Abweichung 0,45 m bei bewegten Drohnen. Ein Client hat dabei den Wächter geflogen. |
| Gefühl | offen, darüber entscheidet dein Spieltest |

Das Wegnetz entsteht beim ersten Start einer Runde in rund 0,25 s, ein Weg kostet im Schnitt 0,6 ms. Ein ruhiger Takt braucht 1,04 statt 0,90 ms, ein lauter mit sechs Drohnen rund 1,6 ms von verfügbaren 16,7 ms. Sechs Drohnen im Bild kosten die Prozessorgrafik in Sparsam 0,4 bis 2,2 ms.

## Etappe 6 · Figuren (fertig am 28.12.2026)

- **Werkzeug:** `tools/model.cjs` erzeugt weiche Formen mit Skelett als `.glb`, so wie `sound.cjs` die Klänge erzeugt. Die Baupläne liegen in `tools/people`. Die 27 Dateien in `model/` lassen sich in Blender öffnen und ersetzen.
- **Dr. Amara Venn:** Ork, kahl mit geometrischem Tattoo, spitze Ohren mit Silberohrringen, Hauer mit Silberkappen, ein bernsteinfarbenes und ein schwarzes Cyberauge, dunkelgrüner Anzug mit hohem Kragen, goldene Brosche, Sektglas.
- **Kade als Mensch:** 1,91 m, sehr breite Schultern, Stiernacken, kantiger Kiefer, kurzes graues Haar, Ohrhörer mit Spiralkabel, anthrazitfarbener Anzug mit Krawattenklammer, freie Unterarme aus Chrom.
- **Kade als Troll:** knapp 2,60 m, geschwungene Hörner mit Platinringen, gepflegte Hauer, dunkles Haar im Zopf, mitternachtsblauer Anzug mit offenem Hemd und Manschettenknöpfen, Schulterholster, Chromhände, Sektglas.
- **Zufällige Wahl:** Der Host wählt beim Start jedes Runs eine der beiden Varianten, die Chance ist gleich groß. Alle Spieler sehen dieselbe, auch wer später dazukommt. Mit `Feuerprobe.exe -- kade=troll` oder `kade=mensch` legt der Host sie fest.
- **Gleiche Regeln:** Sichtweite, Nachweise, Keycard und Taschendiebstahl unterscheiden sich nicht, so wie im Abenteuer. Der Troll geht im Personalflur mittig und hält am Ausgabefenster und am Kabinettlift etwas früher an. Eine Gästegruppe steht jetzt gut einen halben Meter weiter östlich, sie war beiden im Weg. Jede Variante spricht eigene Sätze aus dem Leitfaden.
- **Leben in den Figuren:** Alle blinzeln und sehen den an, der vor ihnen steht. Venn hebt das Glas. Kade zuckt kurz mit Händen und Schultern, greift als Mensch ans Ohr und nippt als Troll am Sekt. Trägt er die Keycard, hängt sie sichtbar an seinem Gürtel.
- **Runner:** neun Modelle, eins je Vorlage und eins für die freie Wahl. Eine Verkleidung färbt weiterhin nur die Kleidung um.
- **Bastion (nachgerüstet am 30.12.2026):** 2,50 m groß wie Kade als Troll, vorher war er nur ein wenig größer als der Rest. Jetzt stimmt alles dazu: Blick von weiter oben, längere Arme beim Benutzen und Versorgen und längere Schritte. Tempo und Gesundheit bleiben gleich. Geduckt misst er kaum mehr als die anderen, damit er unter Lichtschranken und durch enge Stellen passt. Über Möbel klettert er nur, wo er danach auch stehen kann. Beim Gehen mit gezogener Waffe ragte seine Brust bei weitem Sichtfeld ins Bild, das ist behoben.
- **Kessel (nachgerüstet am 30.12.2026):** 1,50 m groß, bisher sah man das nur von außen. Jetzt schaut er aus 1,39 m statt aus 1,65 m, muss zum Benutzen 8 % näher heran und braucht weniger Platz. Er erreicht trotzdem alles, was die anderen erreichen, hält im Pool den Kopf über Wasser und muss sich unter den Lichtschranken weiterhin ducken. Tempo und Gesundheit bleiben gleich.
- **Größe und Treffer:** Getroffen wird, wen ein Gegner lange genug sieht. Die Größe zählt also nur über die Deckung, und das macht wenig aus. An zufälligen Plätzen ist Kessel im Stehen auf 112 in rund 12 % der Fälle verdeckt, in denen andere zu sehen sind, auf 110 und 111 in 1 %. Geduckt sind es 2 bis 5 %. Bastion ist nur geduckt etwas häufiger zu sehen, in 2 bis 4 % der Fälle.
- **Alle anderen:** Eingreifteam, Bürowache, Empfang, Personal an den Garderoben und die Besucher auf 112. Die 80 Gäste verteilen sich auf zehn Körperformen, darunter Orks, Trolle, Elfen und Zwerge.

**Beim Bauen geändert:**

- Den Schatten eines Gasts wirft jetzt ein gröberes Modell. Vorher kostete die Gala in Hoch knapp die Hälfte mehr Grafikleistung als vor der Etappe, jetzt ist es ein Fünftel. Im Bild ist kein Unterschied zu sehen.
- Auf den Rechnern der Mitspieler läuft Kade zwischen zwei Meldungen des Hosts gleichmäßig weiter. Vorher rutschten dort seine Füße.
- Runner und Eingreifteam stehen jetzt aufrecht. Ihre Knie waren im Stand immer stark gebeugt, bei den alten Kastenfiguren fiel das nur nicht auf.
- Die Schulterkamera hält zusätzlich einen Zentimeter Abstand zu jeder Wand. Im Treppenhaus steckte sie sonst für ein einzelnes Bild in einer Mauerecke.
- Eine Aufklärungsdrohne konnte selten mitten in einem Türsturz anhalten. Sie prüft ihren Halteplatz jetzt an fünf Punkten auf freie Höhe.

Dateien: neu `tools/model.cjs`, `tools/people/`, `model/`, `model.gd`, `person.gd`, `soft.gdshader`, `crowd.gdshader` und `test/cast.gd`; geändert unter anderem `kade.gd`, `gala.gd`, `guests.gd`, `figure.gd`, `venue.gd`, `response.gd`, `mission.gd`, `wardrobe.gd`, `view.gd`, `drones.gd` und `paths.gd`.

| Bedingung | Ergebnis |
|---|---|
| Beide Kades entsprechen den abgenommenen Entwürfen | im Bildvergleich ja, im Spiel entscheidet dein Blick |
| Venn im Vergleich mit ihrem Porträt | offen, das nimmst du ab. Das Bild dazu ist `fps/build/vergleich/etappe-6_figuren.webp`. |
| Beide Varianten laufen ihre Runde ohne Anstoßen | ja, auf 55 und 53 m Weg berührt keine eine Wand. Der nächste Gast steht 0,97 m neben der Linie. |
| Vier lokale Instanzen zeigen dieselbe Variante | ja. Der Host hatte den Troll, die drei anderen sahen ihn auch, einer kam erst später dazu. |
| Füße bleiben auf dem Boden | ja, keiner sinkt ein oder schwebt. Ein Fuß am Boden rutscht höchstens 2 cm in einer Zehntelsekunde. |
| Gala mit 80 Gästen flüssig in jeder Stufe | Auf der Prozessorgrafik in Sparsam ja: 27 statt 22 ms pro Bild, also rund 37 Bilder pro Sekunde. Mittel und Hoch bleiben dort mit 71 und 110 ms zu langsam, vor der Etappe waren es 58 und 91 ms. Auf der RTX 4080 lag Hoch vorher bei 1,5 bis 1,8 ms. Neu messen ließ sie sich nicht, weil ein anderes Programm sie auslastete. Hochgerechnet sind es rund 2 ms. |

Je Figur sind es höchstens 32.000 Dreiecke und 0,8 MB. Der Rechentakt ist gleich geblieben, das Spiel lädt knapp 0,1 s länger.

## Etappe 7 · Mehr Raum (fertig am 28.12.2026)

Die Räume haben wirklichkeitsnahe Maße, und die wirken am Bildschirm eng. Faktor 1,25 macht Flure und Decken luftiger, ohne dass die Gala leer aussieht. Bei 1,5 hätten sich die Gäste darin verloren, Türen und Theken hätten wie für Riesen gebaut gewirkt.

- **Alles wirkt 1,25-mal so groß:** Runner, Wachen, Gäste, Kade, Venn, Drohnen, Waffen und Kameras sind ein Fünftel kleiner. Für euch sieht das aus wie ein größeres Gebäude. Wände, Aufzüge, Wachrunden und Zeitlimits gelten unverändert weiter.
- **Personalflur:** 2,60 statt 2,00 m breit. Das wirkt jetzt wie 3,25 m.
- **Eventbüro:** 4,00 statt 3,50 m tief, der Gang davor 2,10 statt 1,50 m breit. Im Westen bleibt der Gang schmal, weil dahinter der Leiterschacht liegt. Sicherheitsraum und Materiallager geben gut einen halben Meter ab und wirken trotzdem größer als vorher.
- **Serverraum:** zwei statt drei Schrankreihen, die Gänge dazwischen sind 1,65 statt 0,70 m breit.
- **Tempo:** Ihr kommt so schnell durch jeden Raum wie bisher. Gefühlt sind das jetzt 5,3 statt 4,2 m/s im Gehen und 8,3 statt 6,6 m/s im Sprint.
- **Entfernungen:** Kompass, Drohnenanzeige, Ausrüstung, Fallschirmsprung und README nennen umgerechnete Meter.
- **In Reichweite geblieben:** Lichtschalter, Lichtschranken, die Brüstung am Ausgabefenster, die Sockel von Karte, Koffer und Edelsteinen und die Wächterdrohne im Sensorgang sitzen tiefer. So funktionieren Greifen, Deckung und Zielen wie vorher.
- **Möbel:** Theken, Schreibtische und andere Möbel wirkten danach ein Viertel zu groß. Das hat Etappe 8 behoben.

**Beim Bauen repariert:**

- Im Durchgang zur Gala stand ein Pfosten, durch den man hindurchlief, und die Schilder schwebten in der Öffnung. Jetzt hängen sie an einem Türsturz.
- Kein Schild ist mehr spiegelverkehrt zu lesen. Von hinten ist es unsichtbar.
- Im Hintergrund des Hauptmenüs lagen ein roter Leuchtbalken und Regentropfen mitten im Büro. Beides ist weg.

Dateien: neu `size.gd` mit dem Faktor; geändert `tools/level.cjs`, `layout.json`, `stage.gd`, `venue.gd`, `annex.gd`, `plant.gd`, `lights.gd` und fast alle Skripte, die Körpermaße oder Entfernungen enthalten.

| Bedingung | Ergebnis |
|---|---|
| Laufwege, Regeln und Zeitlimits gelten weiter | alle 81 Prüfungen bestanden, darunter neun vollständige Runs und die drei Koop-Strategien |
| Die kleineren Figuren finden keine Abkürzungen | auf sechs Ebenen stehend und geduckt geprüft. Neu erreichbar ist nur eine Nische von 0,6 m² hinter der Lasertafel auf 110. |
| Schulterkamera hat mehr Platz | Anteil der Blickrichtungen mit weniger als 1 m: Personalflur 10 statt 32 %, Eventbüro 24 statt 34 %, Serverraum 28 statt 34 %, im ganzen Gebäude 8 statt 11 % |
| Gefühl | offen, darüber entscheidet dein Spieltest. Achte auf das Tempo und darauf, dass Ziele auf gleicher Strecke etwas kleiner sind. |

Der Vergleich vorher und nachher ist `fps/build/vergleich/etappe-7_raum.webp`.

## Etappe 8 · Kunst, Möbel und Räume (fertig am 28.12.2026)

Alle Räume sind neu eingerichtet, im Stil von Cyberpunk und Shadowrun: Neonkanten, Chrom, Holo-Anzeigen, offene Kabel und ein paar arkane Zeichen. Bibliothek und Suite behalten Holz und Leder als Gegensatz.

- **Galerie und Salon 111:** acht verschiedene Kunstwerke statt drei ähnlicher Ringe. Zu jedem öffnet sich eine AR-Tafel mit Alter, Herkunft und Wert, manche verraten mehr.
- **Tresor 110:** Cybertech, ein schlagendes Herz im Tank, eine Büste mit Chromschädel, eine verzauberte Schale mit Aura in der Astralsicht, Waffen, Schatulle, Bücher und Archive.
- **Gala:** Bühne, Bar und Buffet stehen für Quartett und Kellner in Etappe 10 bereit.
- **Vorbereitet zum Zerbrechen:** Flaschen, Gläser, Vitrinen, Lampen, Vasen und Bildschirme sind einzeln erfasst.
- **Schranke auf P2:** Sie hält jetzt auf, daneben führt am Pförtnerhaus ein Durchgang für Fußgänger vorbei.
- **Schild am Foyer:** Es hängt an einem Türsturz und ist von beiden Seiten richtig zu lesen.

**Auf einen Blick erkennbar**

| Ort | Objekte | Daran erkennbar |
|---|---|---|
| Gäste-WC 111 | Waschtische, Kabinen mit Toiletten | Becken mit Armatur, Spülkasten, Brille und Deckel, Papierrolle, Handtuchspender |
| Bad der Suite 112 | Badewanne, Dusche, Toilette, Doppelwaschtisch | freistehende Wanne mit Wasser und Armatur, Glaswand mit Brausekopf und Abfluss |
| Schlafraum und Ankleide 112 | übergroßes Bett, Nachttische, Schränke | Kopfteil, Kissen, Decke mit Falten, Maßanzüge auf der Stange |
| Küche 111 | Herd, Backofen, Spüle, Kühlschrank | Kochfelder mit Topf und Pfanne, Drehregler, Ofentür mit Griff, Abzugshaube |
| Pantry und Bar 112 | Theke, Flaschenregal, Kaffeemaschine | Flaschen, Gläser, Zapfhahn, Barhocker |
| Umkleiden 111 und P2 | Spinde, Bänke, Waschbecken, auf 111 auch das Personal-WC | Lüftungsschlitze, Schloss, Kleiderhaken, Uniformen |
| Bibliothek und Arbeitszimmer | Kamin, Sessel, Bücherregale, Schreibtisch | Flammen auf Holzscheiten, Armlehnen, Tischlampe, Papiernotizbuch |

**Pool mit Cocktailbar**

Dieser Wunsch kam während der Etappe dazu.

- **Tiefer:** Das Wasser ist für euch knapp 1,30 statt 0,60 m tief und reicht bis zur Brust. Zwischen der Terrasse und den Decken von Foyer und Bibliothek darunter liegen nur 80 cm. Deshalb hat der Pool jetzt einen erhöhten Rand mit Stufen an beiden Enden.
- **Im Wasser:** Ihr watet gut halb so schnell wie an Land. Geduckt taucht ihr unter und seht alles in der Farbe des Wassers.
- **Bar „Uferlos“:** Sie steht halb im Pool, mit fünf Hockern im Wasser, drei auf der Terrasse, Flaschenregalen und Barkeeper. Hinter den Tresen kommt man trocken.

**Spiegel, Glas und Wände**

- **Spiegel** hängen im Gäste-WC, im Bad der Suite, in beiden Umkleiden und an der Garderobe im Foyer, in der Ankleide steht einer auf dem Boden. Ihr seht euch selbst, eure Mitspieler und die Wache, die hinter euch den Raum betritt.
- **Spiegelglas am Sicherheitsraum:** Vom Foyer aus ist es ein Spiegel, von innen blickt ihr hinaus. Für Wachen und Schüsse bleibt es eine Wand.
- **Kosten im Griff:** Nur der nächste sichtbare Spiegel ist lebendig, die anderen zeigen den Raum ohne Personen. In Sparsam gilt das für jeden. Ein Spiegel im Spiegel bleibt matt, und Schatten fehlen im Spiegelbild. Der Unterschied ist kaum zu sehen, spart im Foyer aber ein Drittel der Rechenzeit.
- **Reflexion im Glasaufzug:** Kabine, Geländer und Fahrgäste spiegeln sich in allen drei Stufen leicht in den Scheiben. Die Stadt bleibt dahinter gut zu sehen.
- **Wanddeko:** 262 Teile, von Gemälden und Reliefs bei der Gala über Stadtkarte und Uhren im Privatbereich bis zu Dienstplänen, Warntafeln, Fluchtplänen und Graffiti auf 110 und P2.

Dateien: neu `furniture.gd`, `gallery.gd`, `decor.gd`, `mirror.gd`, `pool.gd`, sieben Shader, `tools/things.cjs` mit den Bauplänen in `tools/things`, `model/things.glb`, `model/pictures.svg` und `test/art.gd`; geändert alle Module, die Räume bauen.

| Bedingung | Ergebnis |
|---|---|
| Kein Exponat doppelt, jede Tafel lesbar | 14 Stücke, jedes einmal. Der Test stellt sich vor jedes und misst Größe, Blickrichtung und freie Sicht der Tafel. |
| Alle Laufwege sind frei | alle 82 Prüfungen bestanden, darunter neun vollständige Runs und die drei Koop-Strategien. Auf sechs Ebenen ist die begehbare Fläche mit dem Stand vor der Etappe verglichen. Zu ist nur die Ecke hinter der Toilette im Bad der Suite, knapp 1 m² ohne Durchgang. |
| Jedes Objekt sofort erkennbar | Alle Räume sind im Bild geprüft. Darüber entscheidet dein Spieltest. |
| Spiegel und Scheiben zeigen die eigene Figur richtig | in beiden Ansichten, stehend, geduckt und bewaffnet geprüft, dazu eine Fahrt im Glasaufzug |
| Hoch bleibt vor einem Spiegel unter 5 ms | 1,9 bis 2,6 ms an elf Stellen vor Spiegeln, in Mittel 1,2 bis 1,6 ms |

Grafikkosten pro Bild bei 1920 × 1080, an denselben Orten vor und nach der Etappe gemessen:

| | Vorher | Nachher |
|---|---|---|
| RTX 4080, Stufe Hoch | 1,0 bis 2,3 ms | 1,1 bis 2,4 ms |
| Prozessorgrafik des Ryzen 7 7700X, Stufe Sparsam | 16 bis 29 ms | 16 bis 32 ms |

Auf der Prozessorgrafik läuft die volle Gala damit nur noch mit gut 30 Bildern pro Sekunde. Entfernte Formen werden in Sparsam gröber gezeichnet, das spart dort bis zu einer Millisekunde.

Der Vergleich vorher und nachher ist `fps/build/vergleich/etappe-8_einrichtung.webp`, der Pool `fps/build/vergleich/etappe-8_pool.webp`.

## Etappe 9 · Treffer und Zerstörung (fertig am 28.12.2026)

| Wunsch | Vorher | Jetzt |
|---|---|---|
| Patronenhülsen | 15 mm lang, dunkel, nach vier Sekunden weg | doppelt so groß und hell. Die letzten 160 bleiben liegen, prallen von Wänden ab und liegen auch auf Stufen und Tischen. |
| Einschusslöcher | 5,5 bis 8 cm groß, auf dunklen Wänden kaum zu sehen | deutlich größer mit hellem Rand, eigene Formen für Putz, Holz, Metall, Glas, Stein, Stoff und Lack |
| Funken | an jeder Wand dieselben zwölf Striche | nur an Metall und Bildschirmen, mit kurzem Licht. Putz staubt, Holz splittert, Wasser spritzt. |
| Zerstörbares Glas und Umgebung | fehlte | Flaschen, Gläser, Vasen, Vitrinen, die Duschwand, Lampen und Bildschirme zerbrechen. Dazu kommen 18 Scheiben: das Spiegelglas am Sicherheitsraum, zwei Fenster in den Diensträumen auf P2, die Glasfronten zur Sky-Terrasse und die Galerietür des Arbeitszimmers, die jetzt aus Glas ist. |
| Rauchgranate | fehlte | fliegt, prallt ab und füllt den Raum 12 Sekunden lang mit gezeichnetem Rauch. Wachen, Kameras, Kade, Drohnen und Eingreifteam sehen nicht hindurch. |
| Sprengladung | fehlte | eine pro Person und Run, zündet nach fünf Sekunden. Öffnet jede Tür in der Nähe, auch den Tresor, zerbricht Glas im Umkreis und löst den Lockdown aus. |

- **Glas:** Scharfe Schüsse zerbrechen es und fliegen weiter, Impulse nicht. Danach ist der Weg frei, für euch und für die Blicke der Wachen. Schritte auf Scherben sind fast doppelt so laut wie normale.
- **Über dem Abgrund:** Außenscheiben, Geländer und Glasaufzug bekommen nur Risse.
- **Lampen:** Ist die letzte Lampe eines Raums zerschossen, ist es dort dunkel. Der Schalter hilft dann nicht mehr.
- **Koop:** Der Host entscheidet, was zerbricht. Der eigene Schuss wirkt trotzdem sofort.

**Räume korrigieren: Markieren mit M**

Dieses Werkzeug kam während der Etappe dazu. Im Spiel setzt **M** eine nummerierte Markierung auf das, was ihr anseht. Haltet ihr die Taste, spannt ihr einen Bereich auf. Dazu könnt ihr eine Notiz schreiben. Bild, Koordinaten und das getroffene Bauteil liegen danach in `fps/build/markierungen`. Dann genügt zum Beispiel „Markierung 3: die Theke einen halben Meter nach links“. Ich lese Ort und Bauteil nach, ändere den Bauplan und zeige dir ein Bild vorher und nachher. Kleine Korrekturen gehen so jederzeit zwischen den Etappen.

Räume im Godot-Editor zu verschieben, hilft dagegen nicht. Sie entstehen bei jedem Start neu aus dem Code.

**Erste Runde: Markierungen 2 bis 14 (umgesetzt am 28.12.2026)**

| Nr. | Ort | Änderung |
|---|---|---|
| 2, 3, 4 | Gala 111 | Die drei Skulpturen stehen wieder auf Sockeln. Die waren in Etappe 8 verloren gegangen. |
| 5 | VIP-Lounge 112 | Schild und Seil vom Atrium in den Salon sind weg. |
| 6 | Wartung 112 | Die Steigleiter endet auf 111. Zwischen 110 und 111 bleibt sie, dort führt der Weg zum Stromausfall entlang. |
| 7 | VIP-Lounge 112 | Die Freitreppe steigt jetzt an der Südseite des Atriums nach Osten. Der Umgang ist rundherum begehbar, und oben kommt ihr drinnen an. |
| 8 | Gala 111 | Die Tür zum Arbeitszimmer ist von der Gala aus ein Spiegel. Von innen seht ihr hindurch. |
| 9 | Foyer 111 | Die Leuchtlinien im Boden treffen sich in sauberen Ecken. |
| 10 | Skycab-Lobby 112 | Das Schild am Empfang ist weg. Reservieren könnt ihr dort weiter. |
| 11 | Pantry 112 | Der Speiseaufzug steht mit dem Rücken an der Westwand und öffnet nach Osten. Wer mitfährt, dreht sich unterwegs. |
| 12 | Personalflur 111 | Die Außenleiter steht in einer Ecke der Terrasse hinter einer Wand. Daneben führt eine Personaltür hinaus. |
| 13 | Salon Nord 111 | Eine Glastür führt auf die Terrasse. Unter einem Vordach steht eine der 16 Gästegruppen. |
| 14 | Foyer 111 | Am Glasaufzug öffnet nur noch die Tür zum Ausstieg. |

In die Räume und unter das Dach der Poolbar regnet es nicht mehr hinein, dafür seht ihr den Regen jetzt auch von drinnen. Vorher und nachher zeigt `fps/build/vergleich/markierungen_2-14.webp`.

**Zweite Runde: Markierungen 15 bis 17 (umgesetzt am 29.12.2026)**

| Nr. | Ort | Änderung |
|---|---|---|
| 15 | Gala 111 | Das Leuchtlogo über der Bar ist weg. Auf dem Tresen steht dafür eine goldene Cocktailkarte ohne Preise. |
| 16 | Küche 111 | Das Schild ist weg, ebenso Ramen-Hologramm, Warntafel und Dienstplan. Jetzt gibt es eine Kräuterwand, einen Weinschrank, eine Menütafel und ein Gericht der Spitzenküche als Hologramm. |
| 17 | Waschraum am Salon Nord | Kein Graffiti mehr. Kabinen, Waschtisch und Wände passen jetzt zur Gala. |

Vorher und nachher zeigt `fps/build/vergleich/markierungen_15-17.webp`. In den Räumen für Gäste verhindert ein Test, dass Werbung, Graffiti oder Aushänge zurückkehren. In Personalräumen und auf P2 bleiben sie.

**Beim Bauen repariert:** Die Türen von Arbeitszimmer, Bibliothek und Suite verschwinden offen ganz in der Wand. Vorher schoben sich Blatt, Griff oder Schild vor Bilder und Uhr.

**Dritte Runde: Markierungen 18 bis 21 (umgesetzt am 29.12.2026)**

| Nr. | Ort | Änderung |
|---|---|---|
| 18 | Sicherheit 110 | Alle drei Lichtschranken sind nach Westen gerückt. Jede reicht von Wand zu Wand, auch bei offener Schleuse. Die westliche endete ebenfalls in der Luft, am Durchgang zu den Drohnen. |
| 19 | Sky-Terrasse 112 | Die Tafel ist weg. Am Mast hängen jetzt Winde, Seil und Laufrolle der Crew, darüber ein AR-Zeichen. Ebenso an Pyramide, Wintergartenluke und Absprung. |
| 20 | Service 112 | Der Speiseaufzug sitzt 95 cm weiter links und schließt auf 112 und in der Küche bündig mit der Wand ab. |
| 21 | Wintergarten 111 | Ein Garten mit Wasserfall, Bach unter einer Glasbrücke, Seerosenteich, vier Hochbeeten und Kirschbaum. Der Steinweg ist von Tür zu Tür frei. |

Aus Nummer 19 ist eine Regel für alle Schriften geworden: In den Räumen für Gäste stehen Buchstaben aus Messing, bei Personal und Technik schlichte Schilder. An den Wegen der Crew zeigen Geräte und ein AR-Zeichen, wo es weitergeht. Ich habe dafür alle rund 130 Schilder durchgesehen, weitere Markierungen dazu sind nicht nötig. Vorher und nachher zeigt `fps/build/vergleich/hinweise-18-21.webp`.

**Geister in der Gala, behoben am 29.12.2026:** Beim Gehen durch die Menge blitzten Gäste kurz an falschen Stellen auf. Alle Gäste eines Modells teilen sich eine Zeichenliste, in der jeder beim Drehen und Gehen den Platz wechseln kann. Die Glättung zwischen zwei Rechenschritten zog die Figur dann einmal quer durch den Raum, vom vorigen Besitzer des Platzes zum neuen. Gemessen beim Gehen durch die stehende Menge:

| | Vorher | Nachher |
|---|---|---|
| Bilder mit mindestens einem Geist | 13,3 % | keine |
| Größter Abstand zum richtigen Platz | knapp 21 m | 0 m |

Ein Test in der Rolle `gala` hält das fest.

**Vierte Runde: Markierungen 22 bis 32 (22 bis 31 umgesetzt am 29.12.2026)**

| Nr. | Ort | Änderung |
|---|---|---|
| 22 | Gala 111 | Die Wand zum Wintergarten reicht jetzt bis zur Decke, und keine Pflanze ragt mehr hindurch. |
| 23 | Gala 111 | Der Block unter der Freitreppe ist weg, ebenso der gleiche unter der Treppe zum Dach. |
| 24 | Skycab-Lobby 112 | Ein Wartebereich mit rundem Samtsofa, Champagnerkühler, Gläserpyramide und Häppchen, Messingfernrohr und Gepäckwagen. Eine Servicekraft und drei Gäste warten dort. |
| 25 | VIP-Lounge 112 | Die Tür zur Suite hat normale Höhe und ist von der Lounge aus ein Spiegel. „Privat“ steht nur noch auf einem kleinen Messingschild daneben. |
| 26 | Gala 111 | Das gleiche kleine Schild neben der Tür zum Arbeitszimmer. |
| 27 | Gala 111 | Über dem Lift steht „KABINETT“ in Messing. Im Spiel und in der Anleitung heißt er jetzt Kabinettlift. Die Unterlagen für den Spieltisch sagen weiter Sammlerlift. |
| 28 | Personalflur 111 | Der Durchgang aus Nummer 12 ist zu. Zur Terrasse und zur Außenleiter geht es durch die Küche. |
| 29 | Gala 111 | Kade greift bei Alarm ein, siehe unten. |
| 30 | VIP-Lounge 112 | Zwei Glastüren trennen Lounge und Terrasse vom Skycab. Sie gehen auf, wenn jemand näher kommt. Die Sitzgruppe daneben steht dafür jetzt an der Westwand. |
| 31 | Infinity-Pool 112 | Geländer und Glas über dem Wasser sind weg, das Wasser läuft über die Kante. Hinunterfallen kann niemand. |
| 32 | Service 112 | Deine Frage nach dem leeren Raum. Vier Ideen stehen in Etappe 17. |

Vorher und nachher zeigt `fps/build/vergleich/hinweise-22-31.webp`. Die Bilder und Notizen zu 1 bis 31 liegen jetzt in `fps/build/markierungen-erledigt`.

**Kade bei Alarm (Nummer 29):** Sobald die Gäste fliehen, rennt er zu Dr. Venn, bringt sie in den Wintergarten und jagt dann die Crew über alle Etagen. Er sieht so weit wie das Eingreifteam, zielt aber länger. Mensch und Troll folgen denselben Regeln.

- **Dr. Venn** wartet geduckt auf ihn, höchstens zwölf Sekunden. Vom entferntesten Punkt seiner Runde ist er nach gut sieben Sekunden bei ihr, vier Sekunden später sind beide in Sicherheit.
- **Aufhalten:** Der erste Impuls betäubt ihn acht Sekunden, der nächste vier. Scharf braucht es je nach Crewgröße sieben bis neun Körpertreffer.
- **Keycard:** Sie bleibt an seinem Gürtel. Ihr nehmt sie, solange er betäubt ist, oder von hinten, während er jemand anderen verfolgt.
- **Nur Feueralarm:** Dann bringt er Dr. Venn in Sicherheit und geht zurück auf seine Runde.
- **Werte:** sieben neue in `balance.gd`, sie beginnen mit `kade_` oder heißen `pulse_kade`.

Ungeübte simulierte Runner auf der Flucht vom Tresor, je 20 Versuche. Gezählt sind Runs, in denen niemand zu Boden geht:

| | Ohne Kade | Mit Kade |
|---|---|---|
| Allein, nur Impulse | 90 % | 85 % |
| Zu zweit, nur Impulse | 80 % | 80 % |
| Zu viert, nur Impulse | 100 % | 95 % |
| Mit scharfen Schüssen, 1, 2 und 4 Runner | 100 % | 100 % |

Der Unterschied ist bei 20 Versuchen kaum größer als der Zufall. Ob er sich im Spiel gefährlich genug anfühlt, entscheidet dein Spieltest.

**Nebenbei behoben:** Verließ jemand die Runde, während eine Drohne auf ihn zielte, brach der Host die Berechnung der Drohnen ab.

Alle 126 Prüfungen sind im ersten Durchlauf bestanden, darunter 107 neue Einzelschritte zu Kade und eine Runde zu dritt. Die ZIP-Datei startet entpackt auf beiden Grafikeinheiten. Die Grafikkosten habe ich nicht neu gemessen.

**Fünfte Runde: Markierungen 33 bis 43 (umgesetzt am 29.12.2026)**

| Nr. | Ort | Änderung |
|---|---|---|
| 33 | Materiallager 111 | Aus den offenen Enden an der Decke ist ein geschlossener Blechschacht geworden, auch auf der Seite der Umkleide. An beiden Einstiegen steht eine Klappe mit leuchtendem Rahmen offen, daneben hängt eine Trittschlaufe eurer Crew. Die Klappe über dem Büro stößt ihr beim Aussteigen auf. Innen liegen Kabel und Leuchtstreifen, und euer Runner kriecht auf Knien und Ellbogen hindurch. |
| 34 | Klimazentrale 112 | Die fehlende Wand am Treppenhaus steht. Auf dem Dach war dieselbe Lücke, dort ist sie auch zu. |
| 35 | Gala 111 | Die Spiegeltür zum Arbeitszimmer hat denselben Rahmen wie die zur Suite. Sie ist jetzt normal hoch, darüber geht die Wand weiter. |
| 36 | Dach | Die Gondel hing an zwei Armen, die mitfuhren und in der Luft endeten. Jetzt trägt sie ein Kran mit vier Masten am östlichen Dachrand. Laufkatze und Seile folgen ihr bis hinunter zur Straße. |
| 37 | Personalflur 111 | „Eventbüro“ steht auf einem Schild vor der Fuge, und der Pfeil zeigt in die richtige Richtung. |
| 38 | Tiefgarage P2 | „Fracht“ und „Pförtner“ stehen untereinander und ganz auf der Wand. |
| 39 | Versorgungsgang EG | Die drei Schilder hängen zwischen den Stützen statt dahinter. |
| 40 | Versorgungsgang EG | „Treppenhaus“ und „Lobby“ sind Tafeln, die an Stangen von der Decke hängen. |
| 41 | Treppenhaus | Zwei Zonen mit je einem Tor, siehe unten. |
| 42 | Terrasse 111 | Das Vordach klingt und bricht jetzt wie Glas. Jede seiner fünf Scheiben zerspringt einzeln, die Scherben fallen auf die Terrasse. |
| 43 | Service 112 | Eine Schiebetür aus Stahl trennt Klimazentrale und Servicegang. Sie geht von selbst auf, wenn jemand näher kommt. |

**Zonen im Treppenhaus (Nummer 41):** Unter 110 und unter 111 steht je ein Tor, das ihr beim Gehen und am Seil seht. Bis 109 bleibt alles wie bisher. 110 ist Hochsicherheit: Stahlplatten an den Wänden, rote Geländer, kaltes Licht. Ab 111 beginnt das Penthouse als geschützter Bereich, mit dunkler Vertäfelung, Messing und warmem Licht. Tafeln nennen in beide Richtungen, was hinter dem Tor liegt. Die Tore sind nur Kennzeichnung: Niemand wird kontrolliert oder aufgehalten.

**Weitere Schilder:** Ein Messprogramm hat alle Schriften im Gebäude abgesucht. Sieben weitere schwebten oder waren verdeckt und sind mit korrigiert: „Keycard“ über der Kassette im Eventbüro, „Gondel 03“ am Dachrand, „Service / 112“ und auf 110 zweimal „Sensorik“, „Werkstatt“ und „Klimatechnik / 07“.

Vorher und nachher zeigt `fps/build/vergleich/hinweise-33-43.webp`.

**Sechste Runde: Markierungen 44 bis 48 (umgesetzt am 29.12.2026)**

| Nr. | Ort | Änderung |
|---|---|---|
| 44, 45 | Personalflur 111 | Die breite Lücke zum Frachtaufzug ist zu. Geblieben ist ein Durchgang mit Sturz und dem Schild „Fracht“, so breit wie die zu Küche und Depot. Das schwebende Notausgangsschild ist weg. Beide Markierungen saßen an derselben Stelle. |
| 46 | Skycab 112 | Eine Tür mit Rahmen trennt die Lobby vom Servicegang. Zur Lobby hin ist sie aus Lack und Messing, zum Gang hin aus Stahl, ohne Glas. |
| 47 | VIP-Lounge 112 | Die Wand zum Servicegang ist geschlossen, davor hängt ein Bild. |
| 48 | Service 112 | Eine Stahltür mit Rahmen und ohne Glas trennt Servicegang und Pantry. |

Beide Türen öffnen sich von selbst. Von der Lounge zur Klimazentrale geht es jetzt durch die Pantry neben der Bar oder durch die Lobby des Skycabs.

Vorher und nachher zeigt `fps/build/vergleich/hinweise-44-48.webp`.

**Siebte Runde: Markierungen 49 bis 59 (umgesetzt am 30.12.2026)**

| Nr. | Ort | Änderung |
|---|---|---|
| 49 | Sky-Terrasse 112 | Die Tür zum Skycab ist weg, dort steht jetzt eine durchgehende Glasfront. Von der Terrasse geht es durch die Lounge. |
| 50 | Skycab 112 | Alle drei bis sechs Minuten landet Skycab 12 auf dem Dach. Drei Gäste steigen aus und gehen in die Lounge, drei andere fliegen ab. Die Tafel in der Lobby zählt bis zur nächsten Ankunft. |
| 51 | Pantry 112 | Der Kühlschrank ist weg. |
| 52 | Personalflur 111 | Der Durchgang zur Fracht ist zugemauert. |
| 53 | Materiallager 111 | Eine Wand trennt das Lager vom Raum mit dem Leiterschacht. |
| 54 | Materiallager 111 | Vor dem Leiterschacht steht eine zweiflügelige Sicherheitstür mit Kartenleser, siehe unten. |
| 55 | Deckenschacht 111 | Er führt wahlweise ins Eventbüro oder bis zum anderen Einstieg, also zwischen Umkleide und Materiallager. |
| 56 | Umkleiden, Speiseaufzug | Ein Kleidungsset lässt sich mitnehmen, verschicken und mit **U** unterwegs anziehen. Jeder trägt höchstens eines. |
| 57 | Salon Nord 111 | Die Öffnung hat einen Sturz und einen Rahmen aus Messing. |
| 58 | Poolbar 112 | Die Fliesenwand des Beckens endet vor der Bar. |
| 59 | Lobby im EG | Eine neue Eingangshalle, 18 × 8,6 m groß und bis zu 9 m hoch. |

**Sicherheitstür und Karten (Nummer 54):** Die Tür öffnet sich mit einer der beiden Karten, mit Einbruchswerkzeug, Cyberdeck oder Sprengladung. Wer von 110 heraufkommt, braucht nichts davon. Einmal offen, bleibt sie offen.

| | Technikkarte | Direktionskarte |
|---|---|---|
| Wo | Halter „Ausweise“ im Sicherheitsraum auf 111 | an Kades Gürtel, von hinten zu nehmen, solange er abgelenkt oder betäubt ist |
| Öffnet | Leiterschacht und Sensorzentrale | Leiterschacht, Arbeitszimmer und Suite, dort ohne Alert-Punkt |

Das Einbruchswerkzeug ist das zwölfte Ausrüstungsteil. Es braucht acht Sekunden, zu zweit vier, und erhöht den Alert nicht. Stille bringt es mit, dafür kein Medkit mehr. Dauer und Fundorte sind Vorschläge von mir. Eine dritte Karte oder ein anderer Fundort sind schnell ergänzt.

**Eingangshalle (Nummer 59):** Durch ein gewölbtes Glasdach schaut ihr die beleuchtete Fassade hinauf bis in die Wolken. Dazu kommen Marmor, Messing und Kronleuchter, eine Drehtür zur Straße mit Vordach, Limousine und Verkehr, ein Empfang mit Personal, Sofas und im Boden eine Windrose. Der Glasaufzug steht im Norden, seine Türen und Fahrzeiten sind unverändert. Der Versorgungsgang endet hinter einer Tür für das Personal.

**Folgen für die Wege:** Frachtaufzug, Personaltreppe und Leiterschacht erreicht ihr auf 111 nur noch durch das Materiallager oder die Küche. Bei Alarm und nach eurer eigenen Buchung landen keine Skycabs für Gäste mehr. Eines, das gerade anfliegt, dreht über dem Landekreis ab.

**Geprüft:** Alle 153 Rollen bestehen, neun davon sind neu. Neun waren im ersten Durchgang durchgefallen. Sechs kannten die neuen Räume, Listen und Bastions Größe noch nicht. Eine zum Privatflügel fiel nur einmal durch und bestand danach 15-mal, die Ursache kenne ich nicht. Zwei zeigten denselben echten Fehler, der behoben ist: Euer Skycab und eines für Gäste konnten aufeinander warten, wenn ihr schon im Landekreis standet. Die Grafikkosten sind wie gewünscht nicht gemessen.

Vorher und nachher zeigt `fps/build/vergleich/hinweise-49-59.webp`.

**Achte Runde: Markierungen 60 bis 68 (umgesetzt am 30.12.2026)**

| Nr. | Ort | Änderung |
|---|---|---|
| 60, 61 | Personalflur 111 | Zierleisten der Nachbarwände ragten einen Zentimeter durch die Flurwand. Sie enden jetzt darin. |
| 62 | Skycab 112 | Versehentlich angelegt, nichts geändert. |
| 63 | Personalgang 111 | Schild und Fluchtplan sind weg. Drei Kisten stehen im Raum, dahinter ist ein Versteck. |
| 64, 65 | Personalgang 111 | Beide Schriftzüge sind weg. |
| 66 | Lobby im EG | Das Schild ist weg, seine Nachricht läuft als Leuchtschrift über der Drehtür. Die Halle ist gut vier Meter länger. Vor der Tür steht ein Personenscanner mit zwei Sicherheitskräften. |
| 67 | Lobby im EG | Die Sitzgruppe steht einen Meter weiter südlich. Zwischen ihr und dem Empfang könnt ihr durchgehen. |
| 68 | Lobby im EG | Im Nordosten steht ein schlichter Aufzug aus Stahl für Bewohner und Büros bis 109. Er lässt sich nicht benutzen. Über dem Glasaufzug steht jetzt „Penthouse“. |

**Lobby (Nummern 66 und 68):** Die Halle misst jetzt 18 × 12,8 m. Der Scanner ist ein Tor aus schwarzem Lack und Messing, links und rechts davon trennt ein Glasgeländer den Eingang ab. Wer hindurchgeht, wird von einem Lichtstreifen abgetastet und begrüßt. Daneben stehen ein Troll und eine Elfe im Smoking, mit weißen Handschuhen, AR-Brille und Knopf im Ohr. Sie schauen euch nach, bei Alarm fassen sie sich ans Ohr. Mein Vorschlag war, dass Scanner und Wachen Kulisse bleiben: Sie schlagen keinen Alarm und greifen nicht ein. Die Anzeige am Aufzug der Bewohner wechselt die Etagen, als wäre er unterwegs. Straße, Verkehr und die Läden gegenüber sind um dieselbe Strecke gewandert. Das Schild über den Läden heißt jetzt „Meridian / Arkaden“, vorher stand dort derselbe Text wie auf der Laufschrift.

**Geprüft:** Die ganze Testreihe mit 153 Rollen lief einmal. Fünf fielen im ersten Durchgang durch, vier davon bestanden die Wiederholung. Keine der fünf betrifft den Personalgang oder die Lobby. Bei zweien lag es am Test selbst, beide sind korrigiert. Der eine stellte einen Runner mitten in die Technikkoffer der Klimazentrale auf 112. Der andere kam nicht weiter, wenn ein Skycab für Gäste im Landekreis stand oder der jagende Kade im Weg war. Er besteht jetzt achtmal hintereinander. Die drei anderen (Seil, Fracht, Kellner) sind nur einmal durchgefallen. Vermutlich lag das an der Last auf dem PC, untersucht habe ich es nicht. Die Grafikkosten der längeren Halle sind nicht gemessen.

Vorher und nachher zeigt `fps/build/vergleich/hinweise-60-68.webp`. Bilder und Notizen aller Runden liegen in `fps/build/markierungen-erledigt`, im Spiel steht keine Markierung mehr. Neue zählen ab 69 weiter.

Der Garten kostet bei 1280 × 720 auf der RTX 4080 in der Stufe Hoch bis zu 0,4 ms pro Bild. Auf der Prozessorgrafik des Ryzen 7 7700X sind es in der Stufe Sparsam 4 bis 6 ms, dort läuft er mit rund 50 Bildern pro Sekunde.

Dateien: neu `matter.gd`, `wreck.gd`, `smoke.gd`, `charge.gd`, `marker.gd`, vier Shader, `test/wreck.gd` und `test/marker.gd`; geändert `effects.gd`, `combat.gd`, `weapon.gd`, `lights.gd`, `loadout.gd`, `gear.gd`, `hud.gd`, `stage.gd`, `roof.gd`, `penthouse.gd`, `private_wing.gd`, `garage.gd`, `venue.gd`, `main.gd`, `run.gd`, `tools/sound.cjs` und kleinere Stellen in weiteren Modulen.

| Bedingung | Ergebnis |
|---|---|
| Jedes Material reagiert anders | sieben Arten von Löchern, dazu Staub, Splitter, Funken, Fasern oder Spritzer mit eigenen Geräuschen. An 17 Stellen im Bild geprüft. |
| Alle sehen dieselben Scherben und Löcher | mit drei Instanzen geprüft. Die dritte kommt erst nach der Sprengung dazu und findet dieselben Schäden vor. |
| Kaputtes Glas gibt den Wachen die Sicht frei | geprüft, ebenso der Weg durch die leeren Rahmen. Niemand kann dahinter abstürzen. |
| Die Sprengladung öffnet den Tresor in jeder Lage | in Ruhe, bei Lockdown, bei Notstrom und nach abgelaufener Freigabe geprüft |

Grafikkosten pro Bild bei 1920 × 1080, an sechs Orten vor und nach der Etappe gemessen:

| | Vorher | Nachher |
|---|---|---|
| RTX 4080, Stufe Hoch | 1,2 bis 2,2 ms | 1,1 bis 2,5 ms |
| Prozessorgrafik des Ryzen 7 7700X, Stufe Sparsam | 18 bis 33 ms | 16 bis 32 ms |

Rauch und Explosion mitten in der Gala sind kaum messbar: Auf der Prozessorgrafik bleibt es dort bei rund 31 ms.

Die Übersicht der neuen Effekte ist `fps/build/vergleich/etappe-9_treffer.webp`.

## Etappe 10 · Gala, Klang und Atmosphäre (fertig am 29.12.2026)

Das Vorbild war der 3D-Plan der Web-App (`src/plan3d/gala.js`).

| Wunsch | Jetzt |
|---|---|
| Kellner | Zwei gehen auf 111 zwischen Bar, Buffet und Gästen umher, einer bedient auf 112. Sie warten, wenn ein Runner vor ihnen steht. Bei einem Impuls ducken sie sich, bei der Räumung lassen sie alles fallen und suchen Schutz. |
| Servicedrohnen | Drei bringen Getränke. Mit dem Cyberdeck lasst ihr das Tablett fallen oder fliegt die Drohne selbst. Das Klirren lenkt Kade, Bürowache und Eingreifteam ab, ohne einen Alert-Punkt zu kosten. |
| Hologramm-Quartett | Elfe, Diva, Ork und Troll spielen zwei Violinen, Bratsche und Cello. Bogen und Finger folgen den Noten, die zu hören sind. Bei Alarm und Stromausfall flackern sie und verschwinden. |
| Musik | Ein ruhiges und ein angespanntes Stück kommen von der Bühne. Bei der Räumung reißt die Musik ab, danach bleibt ein tiefer Puls, bei Verfolgung mit Trommeln. |
| Musikanlage | Ein Pult neben der Bühne dreht die Musik 45 Sekunden lang auf. In gut 21 m Umkreis sind Schritte dann nur noch gut ein Drittel so laut. |
| Raumklang | Gemurmel, Lüftung, Server, Küche, Wind und Regen, dazu eigener Hall für jede Art von Raum. Schritte klingen auf Stein, Teppich, Metall und nassem Boden verschieden, im Pool platscht es. |
| Alarm | 16 Drehleuchten, eine Sirene, vier gesprochene Durchsagen und 16 Notleuchten, die bei Stromausfall angehen |
| Draußen | Fliegender Verkehr auf 42 Bahnen, acht Werbetafeln, zwei Kois aus Licht, Dampf, Suchscheinwerfer, Regen auf den Außenscheiben und Donner passend zum Blitz |

**So habe ich entschieden:**

- **Zwei eigene Regler:** „Musik“ und „Umgebung“ stehen in den Einstellungen neben der Lautstärke.
- **Schritte der Verfolger:** Kade und das Eingreifteam hört ihr jetzt kommen, durch Wände leiser. Bisher waren sie stumm.
- **Pause für das Pult:** Nach 45 Sekunden dreht die Haustechnik die Musik wieder herunter. Erst 30 Sekunden später geht es erneut, sonst wären Schritte in der Gala dauerhaft egal.
- **Durchsagen auch als Text:** Die Stimme ist aus Formeln erzeugt und nur teilweise zu verstehen. Eine Spracherkennung hat eine von vier Durchsagen erkannt.
- **Jeder dritte Blitz schlägt nah ein,** die anderen grollen später und leiser.
- **Klarere Außenscheiben:** Sonst wäre die Stadt von drinnen kaum zu sehen.
- **Sparsam zeigt weniger Stadt:** zwei Fünftel der Wagen in einfacher Form, ohne Dampf und Suchscheinwerfer.

In der Schießprobe gibt es weder Kellner noch Musik.

Dateien: neu `staff.gd`, `quartet.gd`, `musician.gd`, `air.gd`, `siren.gd`, `city.gd`, acht Shader, `tools/music.cjs`, `tools/air.cjs`, `tools/voice.cjs`, `tools/things/gala.cjs`, `tools/things/city.cjs`, `test/mood.gd` und `test/mix.gd`; geändert `sound.gd`, `drones.gd`, `machine.gd`, `gear.gd`, `combat.gd`, `wreck.gd`, `roof.gd`, `transit.gd`, `settings.gd`, `ui.gd`, `hud.gd`, `run.gd`, `tools/sound.cjs`, `tools/things.cjs` und kleinere Stellen in weiteren Modulen.

| Bedingung | Ergebnis |
|---|---|
| Kellner und Servicedrohnen versperren keinen Laufweg | Beide sind durchlässig. Alle Runden sind gegen Wände, Möbel und Gäste geprüft, die Drohnen fliegen zwischen den Gruppen über den Köpfen. |
| Kein Übergang knackt | Am aufgenommenen Ton gemessen: kein Knackser zwischen ruhiger und angespannter Musik, bei Alarm, Stromausfall, lauter Musik und beim Wechsel zwischen fünf Orten |
| Schritte und Drohnen bleiben im Alarm hörbar | ebenfalls gemessen: Eigene Schritte und eine Drohne in 7 m Entfernung sind rund 10 dB lauter als Musik und Umgebung. Nur solange die Sirene ruft, gehen Schritte unter. Nach drei Rufen wird sie leiser und seltener. Seit Etappe 16 gelten andere Pegel. |
| Du hast die Mischung mit Kopfhörern freigegeben | **offen.** Zwölf Szenen liegen als Tondateien in `fps/build/ton`, seit Etappe 16 mit angeglichenen Lautstärken. |

Grafikkosten pro Bild, an denselben sechs Orten vor und nach der Etappe gemessen:

| | Vorher | Nachher |
|---|---|---|
| RTX 4080, 2560 × 1440, Stufe Hoch | 2,7 bis 4,5 ms | 2,5 bis 3,9 ms |
| Prozessorgrafik des Ryzen 7 7700X, 1280 × 720, Stufe Sparsam | 12 bis 21 ms | 13 bis 22 ms |

Auf der Prozessorgrafik sind das im Schnitt 0,3 ms mehr, weniger als zwei Messungen am selben Ort voneinander abweichen.

Vorher, nachher und Einzelheiten zeigt `fps/build/vergleich/etappe-10_gala-klang-stadt.webp`.

## Etappe 11 · Veyrath (fertig am 29.12.2026)

Veyrath gehören Turm, Tresor und Koffer. Laut Abenteuer bewertet er die Crew nur, er greift nie an und versperrt keinen Weg. Er bleibt außer Reichweite. Wer auf ihn schießt, beendet den Kontakt.

| Flucht | Auftritt | Dauer |
|---|---|---|
| Glasaufzug | gleitet neben der Fassade mit nach unten, ein Auge auf Höhe der Kabine | 16 statt 8 s |
| Gondel | klettert um die Turmecke, blickt hinein, stößt sich ab | 16 statt 8 s |
| Skycab | bricht aus den Wolken und fliegt neben dem Taxi her | neuer Flug von 17 s |
| Fallschirm | erst zieht sein Schatten vorbei, dann kreist er bis zur Landung | 16 statt 13 s |
| Catering-Van | hockt über der Ausfahrt im Regen, sein Schatten zieht über den Wagen | neue Fahrt von 20 s durch einen Tunnel zur Straße |

Seine Stimme erscheint als Gedankentext mit tiefem Klang. Er beginnt immer mit „Nennt mich Veyrath. Der Turm ist mein.“ Danach folgt je nach Verlauf einer der fünf Texte aus Kapitel 27, wörtlich aus dem Abenteuer.

**So habe ich entschieden:**

- **Reihenfolge der Urteile:** geöffneter Koffer, Zusatzbeute, viel Gewalt, sauberer Run, sonst chaotischer Run. Viel Gewalt heißt: mindestens eine verletzte Person. Sauber heißt: höchstens ein Alert-Punkt, und alle sind an Bord.
- **Überspringen** zählt je Fluchtweg. An Bord müssen alle zustimmen. Die Fahrt läuft hinter der Auswertung weiter.
- **Schüsse auf ihn** gehen auch mit Koffer, vom Sitz und vom Schirm aus. Er verstummt, faucht und fliegt davon. Knapp daneben reicht schon. Der Turm hört davon nichts mehr.
- **Zurückgebliebene** hören die Stimme und lesen den Text, ihre eigene Anzeige bleibt.
- **Landung:** Die Springer kommen im Zickzack versetzt herunter und setzen weicher auf.
- **Rampe in der Tiefgarage:** Sie ist jetzt flacher und endet an einem Rolltor. Dahinter liegt der Tunnel für den Van, zu Fuß kommt dort niemand hinein.

Dateien: neu `veyrath.gd`, `beast.gd`, `ride.gd`, drei Shader, `tools/people/veyrath.cjs`, `tools/things/fine.cjs`, `model/veyrath.glb`, 20 Klänge und `test/veyrath.gd`; geändert `transit.gd`, `special.gd`, `delivery.gd`, `run.gd`, `main.gd`, `view.gd`, `figure.gd`, `posture.gd`, `combat.gd`, `hud.gd`, `sound.gd`, `air.gd`, `garage.gd`, `exterior.gd`, `tools/sound.cjs`, `tools/voice.cjs` und kleinere Stellen in weiteren Modulen.

| Bedingung | Ergebnis |
|---|---|
| Alle fünf Fluchtwege mit allen fünf Texten automatisch durchgespielt | alle 25 Kombinationen, bis zum letzten Wort und bis zur Auswertung |
| Die Szenen laufen ohne Schnitt | In jedem Bild gemessen: Euer Blick springt nirgends, und von 23 Punkten an Rumpf, Kopf, Flügeln, Beinen und Schwanz bewegt sich keiner ruckartig. Veyrath kommt euch nie näher als gut vier Meter und steckt in keinem Gebäude. |
| Nach dem ersten Mal überspringbar | allein und zu zweit geprüft, auch im LAN mit zwei Instanzen |
| Er versperrt keinen Weg und greift nie an | Er hat keine Kollision und keine Angriffe. Nach einem Schuss findet er zu jedem Zeitpunkt einen Weg hinaus, alle halbe Sekunde ausprobiert. Dabei streift höchstens eine Flügelspitze ein Gebäude. |

Grafikkosten pro Bild:

| | RTX 4080, 2560 × 1440, Stufe Hoch | Prozessorgrafik des Ryzen 7 7700X, 1280 × 720, Stufe Sparsam |
|---|---|---|
| Fluchtszenen im Mittel | 0,8 bis 1,0 ms | 6,6 bis 9,1 ms |
| Teuerster Moment | 1,2 ms | 10,9 ms |
| Davon Veyrath selbst | höchstens 0,1 ms | 0,3 bis 0,5 ms |
| Sechs volle Orte im Gebäude, vorher | 1,4 bis 2,3 ms | 12,9 bis 19,3 ms |
| Dieselben Orte, nachher | 1,4 bis 2,3 ms | 12,7 bis 19,3 ms |

Die Szenen im Bild zeigt `fps/build/vergleich/etappe-11_veyrath.webp`. Seine Stimme ist aus Formeln erzeugt. Ich kann sie nicht mit Ohren beurteilen, deshalb steht jeder Satz auch als Text da.

## Etappe 12 · Springen (fertig am 29.12.2026)

- **Leertaste** springt 65 cm hoch, im Gehen gut 2,30 m und aus dem Sprint 3,70 m weit. Der Sprung beginnt sofort und lässt sich in der Luft etwas lenken. Am Dachrand bleibt die Taste der Absprung mit dem Fallschirm.
- **Hinüber:** Über alles zwischen 50 cm und 1,45 m setzt der Runner mit derselben Taste hinweg. Was zu breit ist, besteigt er.
- **Grenzen:** Mit Koffer springt ihr 45 cm hoch und kommt über Hindernisse bis 1,15 m. Im Wasser und beim Ziehen von Verletzten geht es gar nicht. Geländer über dem Abgrund bleiben unüberwindbar.
- **Vom Umgang auf 112 ins Atrium** könnt ihr springen, landet aber laut und lauft danach kurz langsamer. Dasselbe gilt vom Dach auf die Sky-Terrasse.
- **Geräusche:** Eine Landung ist so laut wie ein Sprint, eine harte noch lauter.

**Anders als geplant:** Vorgesehen war eine Grenze von etwa 1,20 m. Damit wären nur Sofas und Schreibtische gegangen, denn die Brüstungen sind 1,30 m hoch und die Tresen bis 1,40 m. Deshalb sind es 1,45 m geworden.

### Neue Wege, über die du entscheidest

Ein Test hat das ganze Gebäude mit der Sprungtaste abgesucht. Außer den beiden gewollten Sprüngen ins Atrium und auf die Sky-Terrasse gibt es genau zwei neue Wege zwischen Räumen:

| Weg | Was er bringt | Mein Vorschlag |
|---|---|---|
| Ausgabefenster zwischen Personalflur und Eventbüro, in beide Richtungen | An die Karte ohne die Bürotür. Die Wache steht direkt davor und die Kamera sieht das Büro. Er lohnt sich also nur, wenn die Wache weggelockt ist. | bleibt |
| Leiterschacht vom Materiallager auf 111 hinunter in die Löschzentrale | Geht schneller als die Leiter, dafür eine harte, laute Landung. Zurück kommt ihr nur über die Leiter. | bleibt |

- **Lichtschranken auf 110:** Darüberspringen hilft nicht, sie lösen auch in der Luft aus. Ducken geht weiterhin.
- **Zerbrochene Fenster:** Durch Springen kommt kein weiterer Weg dazu.
- **Pförtner auf P2:** Durch sein offenes Fenster hättet ihr in die Loge klettern können. Dort sitzt jetzt eine Panzerglasscheibe mit Durchreiche.
- **Möbel:** Auf Tresen, Schreibtische, Kisten und Spinde könnt ihr steigen. Von dort geht es nirgends hin, wo ihr nicht hin sollt.

**So habe ich entschieden:**

- **Keine Räuberleiter:** Auf Köpfen und Drohnen rutscht ihr sofort ab. Zu zweit wären sonst Stellen erreichbar, die kein Test absucht.
- **Treffer im Sprung:** Wer in der Luft getroffen wird, fällt mit seinem Schwung weiter. Koffer und Karte landen auf dem Boden darunter.
- **Aufstehen:** Wer geduckt unter etwas Niedrigem steckt, bleibt unten, bis Platz ist.

**Nebenbei behoben:** Im LAN konnten Drohnen und Mitspieler auf einem der PCs stehen bleiben und dann nachspringen. Den Fehler gab es schon vor dieser Etappe. ENet hält Daten zurück, sobald Antworten etwas länger brauchen. Das ist für langsame Internetleitungen gedacht und jetzt abgeschaltet. Gemessen habe ich je zwölf Runden zu viert, vier davon gleichzeitig auf einem PC, jede rund 14 Sekunden lang:

| | Vorher | Nachher |
|---|---|---|
| Runden, in denen ein Mitspieler hing | 5 von 12 | keine |
| Längste Pause ohne neue Bewegungen der anderen | gut 1 s | 0,17 s |
| Pausen einer Runde zusammen | bis 4,7 s | bis 0,4 s |

Dateien: neu `hurdle.gd`, zwölf Klänge, `test/hop.gd` und `test/ways.gd`; geändert `motion.gd`, `main.gd`, `figure.gd`, `posture.gd`, `view.gd`, `hands.gd`, `weapon.gd`, `sound.gd`, `hud.gd`, `rescue.gd`, `run.gd`, `stage.gd`, `roof.gd`, `penthouse.gd`, `exterior.gd`, `cabin.gd`, `garage.gd`, `tools/sound.cjs` und die Höhenabfragen in weiteren Modulen.

| Bedingung | Ergebnis |
|---|---|
| Sprung in beiden Ansichten und im LAN ohne spürbare Verzögerung | Der Runner verlässt den Boden im ersten Rechenschritt nach dem Tastendruck, 1/60 Sekunde. Im LAN wartet niemand auf den Host. Weicht dessen Stand ab, sind es weniger als 20 cm, und die verteilt das Spiel unsichtbar. Geprüft mit zwei Instanzen auf einem PC. |
| Niemand kann das Gebäude verlassen | An rund 96.000 Stellen in acht Richtungen gesprungen, auch mit zerbrochenen Scheiben: kein Weg hinaus, keine Ecke ohne Rückweg. Zur Gegenprobe habe ich die 29 unsichtbaren Zäune über den Geländern weggelassen, dann findet der Test 3.630 Wege hinaus. |
| Alle bisherigen Wege funktionieren weiter | Alle 105 Prüfungen sind bestanden, darunter sämtliche vollständigen Runs, der Vierertest und die Fahrten, bei denen jetzt auch gesprungen wird. In acht vollständigen Durchläufen steigt der Alert außerdem an genau denselben Stellen wie vor der Etappe. |
| Dir passt das Gefühl | **offen**, das merkst nur du beim Spielen |

Die Grafikkosten haben sich an sechs vollen Orten nicht verändert: 1,4 bis 2,3 ms auf der RTX 4080, 13 bis 20 ms auf der Prozessorgrafik. Die Bilder zeigt `fps/build/vergleich/etappe-12_springen.webp`. Die neuen Klänge habe ich nicht mit Ohren geprüft.

## Etappe 13 · Echtes Treppenhaus (fertig am 29.12.2026)

- **Länge:** alle 122 Stockwerke vom Dach bis P2 in einem Schacht, ohne Nahtstelle. In der Mitte ist er offen, ihr seht bis nach unten.
- **Türen:** Jede Etage hat eine. Sechs gehören wie bisher zum Spiel. Die übrigen tragen Nummer und Mieter, von der Klinik im 91. bis zum Tanzkeller im 25. Durch den Spalt fällt Licht, dahinter ist etwas zu hören. **E** drückt die Klinke, 116 bleiben zu und antworten mit einem Satz.
- **Easter Egg:** Die Tür auf **Etage 66** gibt nach. Dahinter lag zuerst ein leerer, beleuchteter Raum, inzwischen ist es Nonicas Schneiderei, siehe „Easter Egg“.
- **Seilwinde:** Vier Seile hängen im Treppenauge, für jeden Runner eines. Am Geländer öffnet **E** eine Liste mit allen Stopps, ein Klick oder eine Ziffer genügt. Unterwegs hält **E** auf der nächsten Etage, **S** bremst.
- **Erdgeschoss:** Ein Versorgungsgang von 32 m verbindet Treppenhaus und Lobby. Seine Tür liegt in der Nordwand neben dem Glasaufzug. Wo früher die Treppe war, hängt jetzt eine Tafel mit allen Mietern.
- **Verfolger:** Das Eingreifteam läuft jede Stufe selbst. Es braucht 2,4 Sekunden je Stockwerk, so lange wie ihr im Gehen.

Gemessene Zeiten zwischen 111 und EG:

| | Hinunter | Hinauf |
|---|---|---|
| Seilwinde | 21 s | 38 s |
| Sprinten | rund 3 min | gut 4 min |
| Gehen | rund 4,5 min | gut 6 min |

**Anders als geplant:** Zu Fuß dauert es länger als geschätzt, im Sprint rund eine halbe Minute, im Gehen knapp eine ganze. Um das offene Treppenauge lauft ihr einen weiteren Bogen als früher um die Mittelwand.

**So habe ich entschieden:**

- **Am Seil** seht ihr immer durch eure eigenen Augen, für die Schulterkamera ist das Treppenauge zu eng. Schießen geht nicht, getroffen werdet ihr auch nicht.
- **Koffer und Verletzte:** Der Koffer darf ans Seil, ein Partner am Boden nicht.
- **Verbindungsabbruch am Seil:** Koffer und Karte liegen danach auf dem Podest der nächsten Etage.
- **Scanner über dem EG:** Er erkennt eine fehlende Anmeldung auch bei Runnern am Seil.

Dateien: neu `tenants.gd`, `hoist.gd`, `supply.gd`, `vacant.gd`, `well.gdshader`, zehn Klänge und `test/hoist.gd`; neu geschrieben `stairs.gd`; geändert `paths.gd`, `main.gd`, `run.gd`, `response.gd`, `drones.gd`, `posture.gd`, `view.gd`, `hud.gd`, `delivery.gd`, `exterior.gd`, `roof.gd`, `city.gd`, `stage.gd`, `lights.gd`, `look.gd`, `air.gd`, `cabin.gd`, `transit.gd`, `sound.gd`, `tools/sound.cjs`, `tools/air.cjs` und die Entfernungsabfragen in weiteren Modulen.

| Bedingung | Ergebnis |
|---|---|
| Vom Dach bis P2 ohne Sprung im Bild laufen und gleiten | Ein Testlauf sprintet alle 122 Stockwerke am Stück. In 11.498 Bildern bewegt sich die Kamera nie weiter als 16 cm. Am Seil weicht kein Bild mehr als 13 cm von der gleichmäßigen Fahrt ab. |
| Winde mit vier Runnern und bei Stromausfall | Vier Instanzen im LAN gleiten gleichzeitig hinunter, jeder Mitspieler höchstens 6 cm neben der Stelle, die der Host sieht. Bei Stromausfall und Lockdown läuft sie weiter. Geprüft auf einem PC. |
| Jede Etage hat ihre Tür | Der Test drückt auf allen 117 Etagen die Klinke. 116 bleiben zu, die auf 66 öffnet sich. |
| Der Blick in die Tiefe bleibt auch in Sparsam flüssig | 9 bis 14 ms auf der Prozessorgrafik, eine ganze Fahrt am Seil im Mittel 7 ms und im längsten Bild 19 ms. Auf der RTX 4080 sind es in Hoch 2 bis 4 ms. An acht Stellen verglichen kostet das neue Treppenhaus so viel wie das alte. |

Alle 113 Prüfungen sind bestanden. Danach habe ich noch dem Scanner beigebracht, Runner am Seil zu bemerken, und die 13 betroffenen Prüfungen wiederholt. Der Start dauert 0,06 Sekunden länger als vorher. Die Bilder zeigt `fps/build/vergleich/etappe-13_treppenhaus.webp`. Die neuen Klänge habe ich nicht mit Ohren geprüft.

### Etagenliste für die Seilwinde (gebaut am 29.12.2026)

Bisher habt ihr das Ziel mit **4** durchgeschaltet. Jetzt stehen alle sechs Stopps vom Dach bis P2 untereinander, jeder mit Ziffer und Fahrzeit. Eine goldene Raute zeigt, wohin euer Auftrag führt.

- **Am Geländer:** **E** öffnet die Liste und gibt den Mauszeiger frei. Ein Klick oder die Ziffer **1** bis **6** fährt sofort los. Pfeiltasten und Mausrad wechseln die Zeile, **E** bestätigt. **Esc** oder die rechte Maustaste schließt.
- **Am Seil:** Eine schmale Liste steht neben dem Fadenkreuz, und ein Pfeil läuft mit euch mit. Mit Ziffer oder Mausrad wechselt ihr zu einem Stopp, der noch vor euch liegt. Mit **4** ging das schon vorher, nur stand es am Seil nirgends.
- **Auf anderen Etagen:** Steigt ihr unterwegs aus, zeigt die Liste auch dort, wo ihr steht.
- **Etage 66** fehlt in der Liste mit Absicht, damit das Easter Egg geheim bleibt.

Wie gewünscht habe ich nur kurz geprüft: Klick, Ziffern, Pfeile, Mausrad und **Esc**, die Fahrt zu viert im LAN und einige Bilder. Die ganze Testreihe lief danach nicht mehr. Wie sich der Mauszeiger anfühlt, merkt nur ihr im Spiel. Die Liste zeigt `fps/build/vergleich/etappe-13_etagenliste.webp`.

Weil dir die Liste gefällt, funktionieren inzwischen alle Gespräche so, siehe Etappe 17.

Dateien: neu `picker.gd`; geändert `hoist.gd`, `hud.gd`, `lens.gd`, `main.gd`, `ui.gd`, `reticle.gd` und `run.gd`, dazu `test/hoist.gd` und `test/check.gd`.

## Etappe 14 · Balancing (gebaut am 29.12.2026, dein Spieltest steht aus)

| Thema | Vorher | Jetzt |
|---|---|---|
| Betäubungsimpuls | Unbegrenzt, bis 23 m, jeder Treffer betäubt gleich lang | Vier Ladungen, alle acht Sekunden kommt eine zurück, Reichweite 12 m. Jeder weitere Impuls auf dasselbe Ziel wirkt halb so lang: 12, 6 und 3 Sekunden bei Sicherheitskräften, 16, 8 und 4 bei Drohnen. Nach 45 Sekunden auf den Beinen gilt wieder die volle Zeit. |
| Betäubte Kollegen | Fielen niemandem auf | Wer von der Sicherheit sie bis 14 m weit sieht, meldet sie nach drei Sekunden. Ohne Alarm löst das den Alarm aus, danach kostet es einen Alert-Punkt. |
| Notöffnung am Tresor | Offen nach 0,7 Sekunden | Offen nach zehn Sekunden. Die Riegel sind zu hören, die Anzeige zählt herunter. |
| Werte | Auf gut 20 Module verteilt | Alle 118 in `balance.gd`, dazu eigene Werte in `balance.txt` neben der EXE |

Unten rechts zeigt die Anzeige vier Zellen, von denen sich die nächste sichtbar füllt. Am Fadenkreuz stehen die Ladungen, sobald eine fehlt, und „zu weit“, wenn ein Impuls nicht ankäme. Kommt eine Ladung zurück, ist das leise zu hören. Bevor jemand einen Betäubten meldet, zeigt ein Bogen „FUND“ die Richtung.

Gemessen mit simulierten Runnern gegen die echte Sicherheit, je 28 Fluchten vom Tresor zum Glasaufzug. „Ungeübt“ heißt: eine Sekunde Reaktionszeit, unruhige Hand und nur halbes Tempo.

| | Vorher | Jetzt |
|---|---|---|
| Eingreifteam nur mit Impulsen am Boden halten, 1 bis 4 Runner | 100 % der Zeit, niemand wird getroffen | 11 bis 14 % der Zeit, nach rund einer halben Minute liegt der erste Runner |
| Ungeübte Flucht nur mit Impulsen, ohne dass jemand zu Boden geht | 100 % der Runs | 92, 71, 96 und 92 % bei 1, 2, 3 und 4 Runnern |
| Dieselbe Flucht mit scharfen Schüssen | 100 % (zu zweit) | 100, 96, 96 und 100 % |
| Geübtes Duo mit Notöffnung | nicht verglichen | 46 s, trifft in 57 % der Runs auf das Eingreifteam |
| Geübtes Duo mit Sprengladung | nicht verglichen | 36 s, immer vor dem Eingreifteam am Aufzug |

**So habe ich entschieden:**

- **Notöffnung:** Sie war schneller und billiger als die Sprengladung, die sich damit nie lohnte. Jetzt kostet die Sprengladung mehr Alert und spart dafür Zeit.
- **Fund:** Er hebt den Alert höchstens auf 5, wie die Meldungen der Aufklärer. Einen Lockdown lösen Impulse allein also nicht aus.
- **Unverändert:** Rauch, Schutzfeld, Eingreifteam, Drohnen, Sichtweiten und Seilwinde. In der Simulation ist keine Crewgröße klar im Vorteil, und ohne deinen Spieltest wäre jede Änderung geraten.
- **Nebenbei behoben:** Auf der Flucht mit Veyrath nahm der Host nur einen Impuls und sechs scharfe Schüsse an. Jetzt gelten dort dieselben Regeln wie im Gebäude.

**Darauf bitte beim Spielen achten:**

1. Reichen vier Ladungen, oder steht ihr oft ohne da?
2. Sind die zehn Sekunden am Tresor spannend oder nur Warten?
3. Zu wievielt ist welche Etage zu leicht oder zu schwer? Eingreifteam und Drohnen lassen sich für jede Crewgröße einzeln einstellen.
4. Zu dritt könnt ihr rechnerisch durchgehend Rauch legen, 3 × 12 Sekunden in 34. Fühlt sich das zu stark an?
5. Seht ihr Wachen früh genug, und sie euch zu früh?

Eine Notiz wie „zu zweit auf 110 zu leicht“ genügt. Schneller geht es mit einer Zeile in `balance.txt`, die Namen stehen in der README.

Dateien: neu `balance.gd`, `finders.gd`, drei Klänge, `test/balance.gd` und `test/odds.gd`; geändert `combat.gd`, `weapon.gd`, `reticle.gd`, `hud.gd`, `hands.gd`, `response.gd`, `drones.gd`, `rescue.gd`, `run.gd`, `main.gd`, `charge.gd`, `senses.gd`, `sound.gd`, `tools/sound.cjs` und alle Module, die ihre Werte jetzt aus `balance.gd` lesen.

| Bedingung | Ergebnis |
|---|---|
| Jede der drei Strategien hat ihre eigene Stärke | **Gästeliste:** kein Alarm und volles Honorar, im Testlauf 156 s. **Stromausfall:** mit 80 s am schnellsten, aber alles muss in 90 Sekunden Dunkelheit passen. **Frontal:** ohne Karte, Freigabe und Wartezeit, auch als Plan B. Wer nur Impulse schießt, die Lichtschranken unterquert und den Wächter betäubt, endet in der Simulation fast immer bei Alert 4 oder 5 und bekommt 5 statt 3 Nuyen. |
| Der Impuls ist eine Entscheidung und kein Dauerzustand | Ja, siehe Messung. Er ist leise und verletzt niemanden, scharfe Schüsse sind sicherer. |
| Du bist mit dem Schwierigkeitsgrad zufrieden | offen, das entscheidet dein Spieltest |

Alle 118 Prüfungen sind bestanden. Danach habe ich noch die Meldung zu eigenen Werten im Startmenü angepasst und die 53 schnellen Prüfungen wiederholt. Die fertige EXE startet auf beiden Grafikeinheiten und liest `balance.txt`. Die Grafikkosten sind gleich geblieben, auf der Prozessorgrafik in Sparsam 32 bis 36 ms pro Bild an fünf vollen Orten. Die Anzeige zeigt `fps/build/vergleich/etappe-14_balancing.webp`. Die drei neuen Klänge habe ich nicht mit Ohren geprüft.

## Etappe 15 · Multiplayer über Steam (gebaut am 29.12.2026, der Test zwischen zwei Konten steht aus)

| Thema | Vorher | Jetzt |
|---|---|---|
| Runden übers Internet | Nur im LAN, sonst mit VPN oder Portweiterleitung | Über Steam mit der Kennung 480, also „Spacewar“, wie dein Bruder es macht. Steam verbindet die Anschlüsse und verschlüsselt die Leitung. |
| Beitreten | IP-Adresse eintippen | Die Runde eines Freundes anklicken, eine Einladung annehmen oder den Code des Hosts eingeben. Der Code geht auch ohne Freundschaft auf Steam. |
| Pausenmenü | Zeigte die IP-Adressen | Zeigt rechts die Crew mit Laufzeit, den Code und die Freunde, die gerade online sind |
| Verschiedene Fassungen | Fielen erst durch seltsames Verhalten auf | Beide Seiten vergleichen sie vor dem Beitritt, auch im LAN |
| Der Host ist weg | Die anderen standen, bis die Verbindung ablief | Schließt der Host sein Fenster, kehren sie sofort ins Menü zurück und lesen, warum |
| Datenmenge je Mitspieler | 100 bis 150 kB/s | 21 bis 27 kB/s, dazu 4 bis 8 kB/s für Positionen |

**So habe ich entschieden:**

- **Kennung 480:** Sie gehört Valves Beispielspiel und ist zum Testen da. Für Runden unter Freunden reicht das. Eure Freunde sehen „Spacewar“. Eine Veröffentlichung braucht eine eigene Kennung für 100 US-Dollar, im Code ist das eine Zeile.
- **Steam bleibt freiwillig:** Das Spiel meldet sich erst an, wenn jemand „Über Steam spielen“ öffnet. Solo, Training und LAN laufen ohne.
- **Wer die Runde sieht:** nur Freunde des Hosts. Alle anderen brauchen den Code.
- **Fremde Dateien:** Die Erweiterung GodotSteam 4.24 (MIT-Lizenz) und Valves `steam_api64.dll` liegen in `addons/godotsteam`, zusammen 8,6 MB. Das Repository ist öffentlich. Mit dem nächsten Commit wären sie es auch.

**Unter schlechter Leitung geprüft:** Eine nachgebaute Leitung verzögert jedes Paket um 45 ms je Richtung, schwankt um 12 ms und verliert 1,5 %. Darüber laufen alle gemeinsamen Prüfungen und die drei Koop-Strategien in Echtzeit. Vier Fehler kamen dabei ans Licht, die zum Teil auch im LAN auftreten konnten. Alle vier sind behoben:

1. Drückte eine Korrektur den Runner kurz an eine Wand, hielt das Spiel das für eine niedrige Decke und ließ ihn geduckt.
2. Dicht hinter einem Mitspieler hüpfte auf Treppen das Bild.
3. Kamen zwei schnelle Impulse kurz hintereinander beim Host an, zählte nur der erste.
4. Wer ein Ziel im Schwung ansah und sofort E oder Q drückte, verlor Gespräch oder Hack gleich wieder. Jetzt darf der Blick 0,3 Sekunden abweichen.

Und eins mit Steam selbst: Beendete der Host das Spiel, während sich die Leitung noch verabschiedete, hing es in einem Test 13 Sekunden lang. Jetzt wartet es dafür 0,4 Sekunden.

Dateien: neu `steam.gd`, `link.gd`, `rounds.gd`, `addons/godotsteam`, `tools/paket.ps1`, `tools/lizenzen.gd`, `tools/beilage/LIESMICH.txt` und drei Testdateien; geändert `main.gd`, `ui.gd`, `run.gd`, `gear.gd` und `combat.gd`.

| Bedingung | Ergebnis |
|---|---|
| Anmeldung, Raum und Datenversand mit der echten Steam-Bibliothek | Ja, auf diesem PC mit einem Konto und einem privaten Raum. Zwei Instanzen spielten darüber eine kurze Runde, der Weg dazwischen war lokal. |
| Eine Runde zwischen zwei Konten übers Internet | **offen, das könnt nur ihr beide prüfen** |
| Wer Steam nicht hat, merkt nichts davon | Ja. Fehlen Steam oder die beiden Dateien neben der EXE, erklärt die Seite, was zu tun ist. Alles andere läuft. |

Alle 121 Prüfungen sind bestanden, eine erst nach einer Korrektur an der Prüfung selbst. Nach der letzten Änderung habe ich die 56 schnellen wiederholt. Die EXE aus der ZIP-Datei startet auf beiden Grafikeinheiten und meldet sich bei Steam an. Die neuen Seiten zeigt `fps/build/vergleich/etappe-15_steam.webp`, mit erfundenen Namen.

## Etappe 16 · Abschluss (gebaut am 29.12.2026, eure Prüfungen stehen aus)

| Thema | Vorher | Jetzt |
|---|---|---|
| Auge | Zeigte an sehr hellen Stellen bis zu 120 % | Höchstens 100 %. Fallt ihr noch stärker auf, gehen Strahlen vom Auge aus, und in sehr hellem Licht steht „Im grellen Licht“ darunter. |
| Meldungen | Verdeckten in der Ego-Sicht den Zähler an der Waffe | Rücken nach links und brechen um, der Zähler bleibt frei |
| Eigene Schritte | Drückten beim Rennen die Musik um rund 12 dB weg | 6 dB lauter, und die Musik spielt weiter |
| Wachen, Kade, Eingreifteam und Drohnen | Leise. Damit man sie hörte, wichen Musik und Raumklang stark zurück. | 3 bis 8 dB lauter, und Musik und Raumklang weichen weniger. Eine Wache in 6 m Entfernung ging in der Gala unter, jetzt ist sie 5 dB lauter als die Musik. Drohnen hört ihr so gut wie vorher. |
| Zu laute Einzelklänge | Die Sprengladung piepte so laut wie ihre Explosion, die Rauchgranate zischte lauter als ein Schuss, und nichts war über Sekunden lauter als Veyraths Stimme | 4 bis 14 dB leiser, dazu Seilbremse, verschlossene Türen und brechende Scheiben |
| Sirene und Durchsagen | Lagen übereinander | Wechseln sich ab |
| Mehrere Runden nacheinander | Jede beendete Runde ließ 4 MB im Speicher zurück | Es bleibt nichts liegen, auch nach elf Runden sind es 196 MB |

Zwischen der leisesten und der lautesten von zwölf aufgenommenen Szenen liegen jetzt 14 statt 21 dB. Übersteuert ist keine.

**So habe ich entschieden:**

- **Lautstärken:** Notizen aus einem Spieltest lagen nicht vor. Deshalb habe ich gemessen und nur angeglichen, was klar herausfiel. Den Rest entscheidest du mit den Reglern für Lautstärke, Musik und Umgebung oder mit einem Satz an mich, zum Beispiel „Drohnen leiser“.
- **Reihenfolge der Klänge:** Explosion und Schüsse stehen vorn, dann Stimmen und Warnungen, dann Schritte und Drohnen, dahinter Musik und Raumklang.
- **M5 ist damit fertig gebaut.** Verglichen mit dem Projektplan fehlen drei Dinge, die bisher keine Etappe vorsah: die Manabarriere im Klimakanal, ein begrenzter Vorrat an scharfer Munition und Speicherstände.
- **Testskript:** Es misst vor dem Start, wie viel der PC gerade für andere Programme rechnet, und startet entsprechend weniger gleichzeitig. Was durchfällt, läuft am Ende noch einmal allein.

Dateien: neu `test/lasting.gd`; geändert `hud.gd`, `hands.gd`, `sound.gd`, `air.gd`, `charge.gd`, `smoke.gd`, `wreck.gd`, `stairs.gd`, `hoist.gd`, `main.gd`, `test/hud.gd`, `test/mood.gd`, `test/mix.gd` und `test/run.ps1`.

| Bedingung | Ergebnis |
|---|---|
| Alle automatischen Tests bestanden | Ja, 122 Rollen, sieben davon erst im zweiten Anlauf. Nebenher rechneten andere Programme auf rund sieben Prozessorkernen. Fünf Prüfungen zu mehreren kamen dabei aus dem Takt, eine lief ins Zeitlimit, und einmal stürzte Godot beim Start ab. Einzeln wiederholt haben alle sieben bestanden, und in 60 weiteren Starts kam der Absturz nicht wieder. |
| Fertiges Paket | `Feuerprobe.zip` mit 87 MB. Entpackt startet das Spiel auf beiden Grafikeinheiten. |
| Grafikkosten | Nicht neu gemessen, weil die Grafikkarte nebenher beschäftigt war. An Räumen, Licht und Figuren hat diese Etappe nichts geändert. |
| Lange Runde | 18 Minuten Dauerfeuer mit Rauch und Sprengladungen in einer Kopie des Spiels: Das Spiel wird nicht langsamer. Der Speicher wächst in dieser Zeit von 198 auf 236 MB. |
| Jemand hat die Mischung angehört | **offen.** Die zwölf Aufnahmen in `fps/build/ton` geben einen schnellen Eindruck. |

Vorher und nachher zeigt `fps/build/vergleich/etappe-16_abschluss.webp`.

### Was nur ihr prüfen könnt

1. **Ein Run allein oder zu zweit**, für Gefühl und Schwierigkeit. Die fünf Fragen dazu stehen in Etappe 14.
2. **Kopfhörer auf:** einmal durch die Gala schleichen, einmal mit Alarm fliehen. Was ist zu laut, was geht unter?
3. **Steam mit deinem Bruder:** beide mit derselben ZIP-Datei. Erst einladen, danach einmal mit dem Code beitreten.
4. **M6, vier PCs:** eine Runde im LAN, eine über Steam, möglichst mit einem schwachen Laptop dabei. In den Einstellungen steht, wie viele Bilder pro Sekunde er schafft. Zwischendurch soll einer die Runde verlassen und wieder beitreten, und alle vier sollen zusammen Aufzug und Seilwinde nehmen.

Was am Gebäude stört, markiert ihr unterwegs mit **M**. Für alles andere reicht mir eine kurze Notiz.

## Etappe 17 · Ruhigere Anzeige, Klimazentrale und Versteck (gebaut am 29.12.2026, dein Eindruck steht aus)

Dein Eindruck war: zu voll und nicht atmosphärisch genug. Du hast alle neun Vorschläge gewählt und für den leeren Raum auf 112 (Markierung 32) eine Kombination aus Klimazentrale und Versteck der Crew. Während des Baus kam der Wunsch dazu, dass zerschossene Feuerlöscher Rauch ausstoßen.

### Die neue Anzeige

| Nr. | Vorschlag | So ist es gebaut |
|---|---|---|
| 1 | Linse statt Kästen | Keine dunklen Flächen mehr. Die Schrift leuchtet fein wie auf einer AR-Linse, ist leicht gewölbt und hat einen weichen Schatten hinter sich. |
| 2 | Auftrag kommt und geht | Er erscheint oben links, sobald es einen neuen gibt, und verschwindet nach sechs Sekunden, bei langen Sätzen etwas später. Beim ersten Betreten eines Raums steht dort kurz sein Name. |
| 3 | Ziele im Raum statt Kompass | Eine goldene Raute schwebt am Ziel, ein Winkel mit Nummer über jedem Mitspieler. Was außer Sicht ist, wird ein Pfeil am Rand. Ausgänge erscheinen, sobald jemand den Koffer trägt. |
| 4 | Alert nur, wenn er steigt | Bei Routine ist die Ecke oben rechts leer. Ab Verdacht steht dort ein kleiner Ring. Steigt der Alert, wird er drei Sekunden lang groß und nennt die Stufe. |
| 5 | Eine Frist statt Liste | Nur die dringendste, Gefahr geht vor. |
| 6 | Munition an der Waffe | Der Zähler am Gehäuse genügt, in der Schulterkamera steht er klein am Fadenkreuz. Tastenhinweise verschwinden, wenn ihr die Taste benutzt oder eine gute Minute gesehen habt. |
| 7 | Ausrüstung und Crew leise | Kleine Symbole mit ihrer Taste, ohne Namen. Wie es Mitspielern geht, steht nur bei Verletzung an ihrer Markierung. |
| 8 | Gefahr als Licht und Störung | Die Bögen haben weder Name noch Prozent. Der Rand leuchtet rot aus der Richtung, aus der jemand zielt oder trifft. Bei Stromausfall, Betäubung, Hacks und einer Stimme im Kopf flackert die Linse. **Flackern** in den Einstellungen schaltet das ab. |
| 9 | Auge ohne Zahlen | Das Lid zeigt die Sichtbarkeit, zwei Balken das Licht, Wellen den Lärm. Es ist nur beim Ducken da. |

**Tab** holt alles zurück: Einzelheiten zum Auftrag, Crew, Ausrüstung, Ausgänge und alle Fristen. Einmal tippen lässt es stehen, gedrückt halten zeigt es nur so lange. Weiterhin hängt keine Warnung allein an der Farbe, jede Stufe hat auch eine eigene Form.

### Klimazentrale auf 112 (Idee A)

Der Raum hat jetzt Schaltschränke, Gasflaschen, Werkbank und Rohre. Das Pult steht am Personaltreppenhaus gegenüber der Tür, **E** öffnet die Auswahl:

| Wahl | Wirkung |
|---|---|
| Nebel in der Gala oder in der Lounge | 25 s lang sieht dort niemand weiter als 4 m, weder Kade und Wachen noch Kameras, Drohnen und ihr selbst. |
| Kaltluft in der Gala | Alle 50 Gäste im Osten gehen ohne Panik ins Foyer und in den Salon Nord, nach gut 20 s ist der Osten leer. Nach einer Minute kommen sie zurück. Dr. Venn und das Personal bleiben. |

Jeder Eingriff kostet einen Alert-Punkt, weil das Pult ihn mitschreibt. Danach pausiert die Anlage 45 s, und ohne Strom steht sie. Zu zweit lohnt es sich am meisten: Einer bleibt am Pult, der andere geht im Nebel durch die Gala.

### Versteck der Crew (Idee C)

Hinter dem nördlichen Klimagerät hängt ein grauer Kasten. Nur eure Linse zeigt das Zeichen der Crew darüber. Pro Run liegt zufällig eines von drei Dingen darin: Rauchgranate, Sprengladung oder Medkit. Es kommt in eine neue Tasche auf **T**, zusätzlich zu Q und C, und reicht für einen Einsatz. Wer den Kasten öffnet, hinterlässt keine Spur.

### Feuerlöscher

Ein Treffer mit scharfer Munition oder eine Explosion in der Nähe lässt sie platzen. Die Wolke entspricht einer Rauchgranate: gleich groß, 12 s lang, gleiche Wirkung auf Wachen, Kameras, Kade und Drohnen. Bemerkt sie jemand, kostet das ebenfalls einen Alert-Punkt. Impulse richten nichts an. Jede Flasche platzt nur einmal und liegt danach leer am Boden. 19 Stück hängen auf P2, 110, 111 und 112. Zwei auf 110 waren hinter Möbeln verdeckt, die habe ich samt Schild versetzt.

### Zahlen und Prüfungen

Alle neuen Werte stehen in `balance.gd` und lassen sich in `balance.txt` ändern: `air_fog`, `air_veil`, `air_cold`, `air_walk` und `air_rest`. Wegen der Feuerlöscher dürfen jetzt sechs statt vier Wolken gleichzeitig stehen (`smoke_most`), die älteste löst sich dann früher auf.

| Bedingung | Ergebnis |
|---|---|
| Alle automatischen Tests bestanden | Ja, alle 130 Rollen. Im ersten Durchgang fielen drei durch. Eine war nur aus dem Takt und bestand beim Wiederholen. Zwei prüften nach alten Vorgaben: Das neue Türschild und das AR-Zeichen am Versteck kannten sie noch nicht, und ausgeblendeter Nebel zählte als Zeichenaufwand. Nach der Korrektur bestehen beide. |
| Gäste laufen in der Kälte nicht durcheinander | Ja. Startzeiten und Warteplätze sind vorausberechnet, niemand kommt einem anderen näher als 46 cm. Ändern sich die Wege, rechnet `tools/cold.cjs` sie neu aus. |
| Alle Bildschirme zeigen dasselbe | Ja, geprüft mit drei Instanzen. Auch wer mitten in der Kaltluft beitritt, sieht den leeren Osten, das offene Versteck und den leeren Feuerlöscher. |
| Grafikkosten der Linse | 0,2 ms pro Bild auf der RTX 4080, rund 1,1 ms auf der Prozessorgrafik in Sparsam |
| Grafikkosten von Nebel und Kaltluft | bis 0,4 ms auf der RTX 4080 in Hoch bei 2560 × 1440, bis 2,3 ms auf der Prozessorgrafik in Sparsam bei 1920 × 1080 |
| Fertiges Paket | `Feuerprobe.zip` mit 88 MB. Entpackt startet das Spiel auf beiden Grafikeinheiten. Für Runden zu mehreren brauchen alle diese neue Fassung. |
| Wirkt die Anzeige im Spiel ruhig genug, und fehlt euch etwas? | **offen, das entscheidest du** |

Dateien: neu `lens.gd`, `lens.gdshader`, `rim.gdshader`, `climate.gd`, `haze.gdshader`, `stash.gd`, `test/climate.gd`, `tools/cold.gd`, `tools/cold.cjs` und `tools/things/air.cjs`; neu geschrieben `hud.gd`; geändert unter anderem `wreck.gd`, `smoke.gd`, `gear.gd`, `gala.gd`, `mirror.gd`, `special.gd`, `decor.gd` und `balance.gd`.

Vorher und nachher zeigt `fps/build/vergleich/etappe-17_anzeige-und-klima.webp`.

### Gespräche mit der Maus (gebaut am 29.12.2026)

Jede Frage im Spiel lässt sich jetzt anklicken, von der Wartungstür über Kade und Garderobe bis zum Klimapult und zum Hacken einer Drohne.

- **Antworten:** Klick, Ziffer oder Zeile mit Mausrad und Pfeiltasten wählen und mit **E** bestätigen. **Esc** oder die rechte Maustaste bricht ab.
- **Gehen** könnt ihr dabei weiterhin. Wer sich entfernt, beendet das Gespräch wie bisher.
- **Drohnen und Kade** bewegen sich. Solange die Frage offen ist, dreht sich die Ansicht von selbst mit, sonst würde die Verbindung abreißen.
- **Kein Versehen:** Ein Schuss im letzten Moment oder ein doppeltes **E** gibt keine Antwort. Beim Koffer steht der Zeiger zuerst auf „Abbrechen“, weil das Öffnen das Siegel bricht.
- **Frachtaufzug:** Statt mit **4** durchzuschalten, seht ihr beide anderen Ziele auf einmal. Fehlt noch etwas, zum Beispiel der Sonderhalt, steht es daneben.
- **Ergebnis:** Auch von der Abrechnung am Ende führt ein Klick zurück zur Auswahl.

| Bedingung | Ergebnis |
|---|---|
| Automatische Tests | Wie gewünscht nur kurz: Ich habe die Rollen rund um Gespräche, Anzeige, Aufzüge und die Etage 112 laufen lassen, dazu das Team aus vier Instanzen. Sie bestehen, darunter die neue Rolle `talk`. Die ganze Reihe aus jetzt 131 Rollen lief danach nicht mehr. |
| Fertiges Paket | `Feuerprobe.zip` mit 89 MB, startet entpackt auf beiden Grafikeinheiten. Für Runden zu mehreren brauchen alle diese neue Fassung. |
| Fühlt sich der Mauszeiger richtig an? | **offen, das merkst nur du im Spiel** |

Dateien: neu `pointer.gd`, `answers.gd` und `test/talk.gd`; geändert `picker.gd`, `hud.gd`, `main.gd`, `ui.gd`, `reticle.gd`, `transit.gd`, `gear.gd`, `kade.gd`, `run.gd`, `cabin.gd` und `delivery.gd`. Bilder zeigt die unterste Reihe von `fps/build/vergleich/hinweise-44-48.webp`.

### Verspiegelte Außenfenster (gebaut und wieder entfernt am 29.12.2026)

Von außen spiegelten die Fenster die Stadt, von innen blieben sie klar. Das hat dir im Spiel nicht gefallen, deshalb ist es komplett zurückgebaut. Die Fenster sehen wieder aus wie vorher, auch die der Suite zum Wintergarten hin. Die Spiegel und das Spiegelglas im Gebäude sind geblieben, ebenso alles aus den Markierungen 33 bis 43.

| Bedingung | Ergebnis |
|---|---|
| Automatische Tests | Vor dem Rückbau bestanden alle 131 Rollen. Danach habe ich nur die betroffenen wiederholt, sie bestehen: `house`, `art`, `wreck`, `look` und `hud`. Die Rolle `front` gibt es nicht mehr, Gondelkran und Treppenhauszonen prüft jetzt `house`. Es sind also wieder 130. |
| Fertiges Paket | `Feuerprobe.zip` mit 89 MB, startet entpackt auf beiden Grafikeinheiten. Für Runden zu mehreren brauchen alle diese neue Fassung. |

## Easter Egg · Nonicas Schneiderei auf Etage 66 (gebaut am 30.12.2026, dein Eindruck steht aus)

Dein Easter Egg ist eine Hommage an deine DSA-Heldin **Nonica Brigonetti**, die jetzt im Ruhestand ist. Hinter der Tür auf 66 liegt kein Stück Seattle, sondern ihre Schneiderei in Vinsalt: Holz, Putz, Samt und Kerzenlicht, angelehnt an die italienische und französische Renaissance. Kein Neon, keine Bildschirme, keine AR-Schilder. Der gezeichnete Strich bleibt, damit es zum Spiel gehört. Grundlage waren deine 20 Vorlagen in `fps/easteregg`.

### Räume

| Raum | Größe | Was ihr dort findet |
|---|---|---|
| Verkaufsraum | 8,0 × 6,4 m | Hier landet ihr vom Treppenhaus aus: Tresen mit Elle, Waage und Musterbuch, Regale voller Stoffballen, Schaupuppen, Podest mit Spiegel, Butzenscheiben, Kerzenleuchter. Schon von der Tür aus seht ihr durch den Raum bis in den Hof. |
| Werkraum | 8,0 × 6,7 m | Durch einen offenen Türrahmen. Zuschneidetisch mit Scheren, Kreide und Schnittmustern, Webstuhl, Spinnrad, Nähplatz am Fenster, Garnrollen, Stickrahmen, Bügelofen, Hutformen. An der Nordwand stehen die Puppen mit den Kleidern von **Alrik** und **Valjeri**, daneben hängen ihre Porträts, dazwischen ein großer Spiegel. |
| Nonicas Privatzimmer | 8,0 × 6,4 m | Die Treppe hinauf und durch eine Holztür, direkt unter dem Dach. Drei Kleiderständer, Vitrine, Kamin, Bett und ein Fenster zum Hof. Für die Abenteurerin Karten, Seil, Laterne und Reisetruhe, für die Hexe Besen, Kessel und Kräuter, für die Hochstaplerin Schminktisch, Perücken, Siegel und falsche Papiere. |
| Kriechgang | knapp 4 m lang, 0,7 m hoch | In einer Nische hinter einem Wandbehang. Nur kleine, schmutzige Fußspuren auf den Dielen verraten ihn. Hinein geht es nur auf allen vieren, eine Biegung verdeckt das Ende. |
| Rotzfratz’ Höhle | rund 6 × 4 m | Wild und ursprünglich: Lehm, Wurzeln, Felle, Knochen, Feuerstelle, Handabdrücke und Jagdszenen an den Wänden, Pilze, Trommel, Totem. Dazwischen glänzender Kleinkram, der in der Schneiderei gewiss längst vermisst wird. |
| Hinterhof | 13,5 × 13,0 m | Nach deinem Bild „Das letzte Fest“: lange, gedeckte Tafel mit 14 Plätzen und brennenden Kerzen, Weinlaube, Brunnen, Zitronenbaum, Kletterrosen, Bank, erleuchtete Fenster und dahinter die Türme von Vinsalt. Sternenhimmel, kein Regen. |

### Kostüme

| Kostüm | Wo | Daran erkennt man es | Auf dem Kopf |
|---|---|---|---|
| Alrik | Werkraum | blauschwarzer Brokat, halber Umhang mit weißem Phönix, rote Herzen in Dornenranken, auf dem Rücken ein A aus gekreuzten Säbeln | – |
| Valjeri | Werkraum | weinrotes Kleid mit Goldstickerei, schwarze Spitzenärmel, langer Umhang mit dreiköpfigem goldenem Drachen | – |
| Nonica, Abenteurerin | Privatzimmer | geschnürtes Leder, grünes Hemd, Schulterplatten, Gürteltaschen | brauner Fedora |
| Nonica, Hexe | Privatzimmer | geflicktes Leder, Mantel aus Federn und Fell, zerrissene violette Röcke | Stirnreif mit drei Hörnern |
| Nonica, „La Fenice Stellare“ | Privatzimmer | mitternachtsblaues Kleid mit goldenen Federn, Kapuzenumhang | weißgoldene Halbmaske mit Flügeln |
| Rotzfratz | Höhle | Fellumhang, Ketten aus Holz und Zähnen, geflicktes Leder | bemalter Wildschweinschädel |

- **Anziehen:** **E** vor der Puppe, dann zwei Sekunden stillhalten wie an der Garderobe. Danach ist die Puppe leer. Zurückhängen geht genauso, dann tragt ihr wieder eure eigene Kleidung.
- **Für jeden Runner:** Jeder behält seinen eigenen Kopf, das Kostüm passt sich der Statur an, auch bei Kessel und Bastion. Haare, die aus Hut oder Schädel ragen würden, verschwinden darunter.
- **Für alle sichtbar:** auf den Bildschirmen der anderen, in der Schulterkamera, im Spiegel und beim Blick nach unten am eigenen Körper.
- **Stoff:** Röcke und Umhänge haben eigene Gelenke. Sie geben den Beinen nach und schwingen nach. Drache, Phönix, Säbel und Ranken liegen als feine Zeichnung auf dem Stoff.
- **Jedes nur einmal:** Sechs Kostüme reichen für vier Runner.
- **Auf der Gala** geltet ihr damit als extravagante Gäste, mit denselben Regeln wie in der Gästekleidung: Fragt Kade nach, braucht ihr Dr. Venns Freigabe. Eine Verkleidung als Service oder Technik legt ihr dafür ab. Hat er ein Kostüm gemeldet, hilft ein anderes. Einige Gäste lassen eine Bemerkung dazu fallen.

### Schätze und Erinnerungen

An jedem Stück hängt ein kleiner Zettel in Nonicas Handschrift. **E** zeigt ihn groß, als Papier und nicht als AR-Tafel. Die Zettel der beiden Waffen lest ihr beim Ausleihen. Alle Sätze sind Entwürfe von mir, ändere sie, wie du magst. Sie stehen in `relics.gd` unter `PIECES`.

| Stück | Wo | Zettel (Entwurf) |
|---|---|---|
| Nonicas Steckbrief | neben dem Kamin | „Hundert Dukaten. Ich war beleidigt. Inzwischen ist er erloschen und hängt hier ganz gut.“ |
| Falscher Steckbrief von Belzora | gleich daneben | „Kein Wort davon ist wahr. Belzora ist trotzdem stolz darauf.“ |
| Porträt ihrer Eule Velora | über dem Bett | „Velora. Hat alles gesehen und nichts verraten.“ |
| Schild „Helden verboten“ | am Treppenabsatz neben der Holztür | „Aus Jasbidari. Das Dorf hatte genug von Glücksrittern und Abenteurern, die bringen ja nur Chaos. Da ist etwas dran.“ |
| Balestrina | Halter am Schreibtisch | „Leise, höflich und sehr überzeugend. Bitte zurückbringen.“ |
| Rapier | über dem Kamin | „Für Gespräche, die sich nicht vermeiden lassen.“ |
| Amulett des Wahnsinns | verschlossenes Glas in der Vitrine | „Nicht umhängen. Auch nicht ganz kurz. Es hat genug Ärger gemacht.“ |
| Würfelschlüssel aus Bismut | Vitrine | „Einer der Schlüssel zum Quell der Wünsche. Die anderen sucht bitte selbst.“ |
| Magische Handschuhe | Vitrine, auf zwei Holzhänden | „Sie zeigen euch, was ihr sehen wollt. Traut keinem davon.“ |
| Ouos Dolch | Vitrine | „Heilig. Kein Brotmesser, Rotzfratz!“ |
| Vogelmaske aus Maraskan | Vitrine | „Von innen ist sie noch unbequemer, als sie aussieht.“ |

### Balestrina und Rapier

Beide könnt ihr mitnehmen, jede Waffe gibt es einmal pro Run. Sie kommen zu eurer Waffe dazu, **X** oder das Mausrad wechselt auch zu ihnen. Vor ihrem Halter lassen sie sich zurückgeben.

| | Balestrina | Rapier |
|---|---|---|
| Angriff | ein Schuss, danach spannt der Hebel neu, 0,9 s | Stich oder Hieb auf gut zwei Meter, 0,6 s |
| Vorrat | zwölf Kugeln, Nachschub gibt es nicht | – |
| Geräusch | nur ein Luftstoß, löst keinen Alarm aus | keines |
| Eingreifteam | zwei Treffer oder ein Kopftreffer | ein Stich von hinten, sonst drei |
| Kade | drei bis vier Treffer | vier bis sechs Stiche, von hinten zählt jeder dreifach |
| Danach | Der Getroffene ist schwer verletzt wie bei scharfer Munition. Der Alert steigt aber erst, wenn ihn jemand findet. | ebenso |

**Kade fällt nicht beim ersten Treffer.** Er greift dann zum Funkgerät, und vier Sekunden später ist Alarm. Ein Impuls oder schnelle weitere Treffer verhindern den Funkspruch.

Alle Werte stehen in `balance.gd` und lassen sich in `balance.txt` ändern: `ball_count`, `ball_pause`, `ball_range`, `ball_damage`, `blade_pause`, `blade_range`, `blade_damage` und `blade_back`.

### Das letzte Fest

Die Tafel ist gedeckt und leer wie auf deinem Bild. Mit **E** setzt ihr euch auf einen der 14 Plätze, jede Bewegungstaste lässt euch wieder aufstehen. Sitzen alle Runner, hebt ihr gemeinsam die Gläser, und über den Dächern läuten die Glocken von Vinsalt. Spielst du allein, genügt es, dass du sitzt.

Den Trinkspruch hast du selbst geschrieben: „Auf Nonica Brigonetti! Auf dass ihr Stern auf ewig an Phex' Seite strahlt!“ Er steht in `feast.gd` unter `WORDS`.

### Stimmung

- **Linse:** Auf 66 zieht sich die AR-Linse zurück. Zielmarken und Zeichen verblassen, Hinweise stehen in schlichter Schrift auf Papier. Verletzungen, Fristen und Alarm bleiben sichtbar, **Tab** holt den Rest für einen Moment zurück.
- **Licht:** Kerzen, Laternen und Feuer. Ein Stromausfall im Turm ändert hier nichts.
- **Klang:** Türglocke, knarrende Dielen, Kaminfeuer, Brunnen, Grillen, ferne Glocken und aus einem offenen Fenster leise eine Laute. Sirenen und Durchsagen bleiben draußen.
- **Verfolger:** Wer sie mitbringt, hat sie auch dort. Sie finden die Treppe hinauf, in den Kriechgang passen sie nicht. Rotzfratz’ Höhle ist also ein echtes Versteck.
- **Geheim:** Die Tür sieht von außen aus wie jede andere. Etagenliste, Schilder und README nennen die 66 nicht.

### So passt es in den Turm

Der Turm ist zwischen 110 und der Lobby innen hohl. Auf Höhe der 66 sind 46 × 34 m frei, die Schneiderei braucht 22 × 15 m und ein zweites Stockwerk. Kein Aufzug kreuzt diesen Bereich.

Der Hof hat einen eigenen Himmel. Solange eure Kamera auf 66 ist, zeichnet das Spiel Vinsalt statt Seattle, mit Dächern und Türmen in richtiger Entfernung. Ihr geht jeden Meter selbst, nirgends springt das Bild.

Neu für das Spiel ist das Kriechen aus eigener Kraft. Bisher zog euch der Deckenhohlraum automatisch weiter. Hier geht ihr in den Gang hinein, kriecht im eigenen Tempo und könnt umkehren.

### Ergebnis

| Bedingung | Ergebnis |
|---|---|
| Vom Treppenhaus bis in Höhle und Hof führt ein Weg ohne Sprung im Bild | Ja. Der Test geht ihn Schritt für Schritt hin und zurück. |
| In die Höhle kommt man nur durch den Kriechgang, auch nicht mit Springen | Ja. Das prüft der Wegetest, der alle Sprünge durchrechnet. |
| Jedes Möbel und jeder Schatz ist auf einen Blick zu erkennen, nichts erinnert an Cyberpunk | In allen Bildern ja. Ob es für dich passt, siehst du im Spiel. |
| Alle neun Runner tragen alle sechs Kostüme, ohne dass Haare oder Beine herausragen | Ja. 54 Anproben in fünf Haltungen, dazu Bilder beim Laufen, Ducken, Kriechen, Klettern, am Seil und am Boden. |
| Vier Bildschirme zeigen dieselben Kostüme, Puppen, Waffen und Kugeln, auch nach einem späteren Beitritt | Ja. Geht jemand mit der Balestrina aus der Runde, liegt sie wieder auf ihrem Halter. |
| Die Balestrina löst keinen Alarm aus, scharfe Munition weiterhin schon | Ja |
| An der Tafel sitzen alle vier auf eigenen Plätzen, und der Trinkspruch erscheint bei allen zugleich | Ja, höchstens 0,04 s auseinander |
| Im Hof sind Sterne zu sehen, kein Regen und keine Stadt. Von Gondel und Aufzügen aus ist nichts zu bemerken. | Ja. In allen sechs Kabinen wird das Haus auf keiner Höhe gezeichnet. |
| Der Hof kostet in Sparsam höchstens so viel wie die Gala | Ja. Auf der Prozessorgrafik 23 bis 26 ms, die Gala 33 bis 37 ms. Auf der RTX 4080 in Hoch bei 2560 × 1440 braucht die ganze Etage 2,6 bis 4,7 ms, die Gala bis 4,8 ms. |
| Der Start dauert nicht spürbar länger | 0,1 bis 0,5 s mehr als beim vorigen Paket. Nur der allererste Start nach dem Entpacken braucht auf der Prozessorgrafik einmalig gut 20 s, das war vorher genauso. |
| Nichts stockt beim ersten Mal | Zuerst doch: Auf der Prozessorgrafik stand das Bild beim ersten Griff zur Balestrina 0,8 s still und beim ersten Schuss 0,7 s. Jetzt bereitet das Spiel beides im Hauptmenü vor. Seitdem brauchte kein Bild länger als 0,08 s. |
| Alle automatischen Tests bestanden | Ja, alle 144 Rollen mit dem endgültigen Stand, 13 davon sind neu. Im ersten Durchgang waren sieben durchgefallen. Vier zeigten echte Fehler, die behoben sind: Eine unsichtbare Dachkante ragte auf 67 ins Treppenhaus, der Standspiegel im Laden blieb blind, das Haus galt schon beim Start als sichtbar, und zwei leere Teile blieben im Speicher liegen. Zwei Prüfungen kannten die neuen Räume noch nicht, einmal stürzte Godot beim Start ab, wie schon am 29.12. Beim letzten Durchgang rechneten nebenher andere Programme. Drei Gruppen zu mehreren kamen dabei aus dem Takt und bestanden im zweiten Anlauf. |
| Fertiges Paket | `Feuerprobe.zip` mit 139 statt 89 MB, vor allem durch das Haus und 44 neue Klänge. Keine deiner Vorlagen steckt darin. Für Runden zu mehreren brauchen alle diese neue Fassung. |
| Jemand hat die neuen Klänge angehört | **offen.** Ich habe sie nur berechnet und eingemessen. |
| **Fühlt es sich nach Nonica an?** | **offen, das entscheidest du** |

Gebraucht habe ich gut vier Stunden, geschätzt waren vier bis fünf.

Dateien: neu `vinsalt.gd` für Räume, Licht und Himmel, `costumes.gd` und `drape.gd` für Kostüme und Stoff, `relics.gd`, `feast.gd`, `paper.gd`, die Shader `costume`, `relic` und `stars`, `soft.gdshaderinc`, die Modelle `vinsalt`, `alrik`, `valjeri`, `abenteuer`, `hexe`, `fenice`, `rotzfratz` und `nobody`, vier Bildbögen, 44 Klänge, Baupläne in `tools/vinsalt` und `tools/people` und `test/vinsalt.gd`. Dafür entfällt `vacant.gd`. Geändert unter anderem `figure.gd`, `model.gd`, `wardrobe.gd`, `weapon.gd`, `hands.gd`, `combat.gd`, `kade.gd`, `main.gd`, `run.gd`, `hud.gd`, `reticle.gd`, `mirror.gd`, `look.gd`, `lights.gd`, `paths.gd`, `air.gd`, `sound.gd` und `balance.gd`.

Bilder zeigen `etage-66-kostueme.webp` und `etage-66-schaetze-und-tafel.webp` in `fps/build/vergleich`.

### Von dir entschieden am 30.12.2026

1. **Kostüme:** Auf der Gala geltet ihr damit als Gäste.
2. **Balestrina und Rapier:** stark, aber knapp, mit den Werten aus der Tabelle oben.
3. **Deine Bilder:** Porträts und Steckbriefe sind verkleinert und im gezeichneten Look im Spiel. Die Originale bleiben auf deinem PC. `fps/easteregg` wird weder eingecheckt noch ins Paket gepackt.
4. **Festtafel:** Hinsetzen und anstoßen.

Offen sind nur die Texte auf den Zetteln, sie sind Entwürfe von mir. Möchtest du Nonica selbst zu Wort kommen lassen, lege ich gern einen Brief von dir auf ihren Schreibtisch.

## Hauptmenü in mehreren Stufen (Plan vom 30.12.2026, noch nicht gebaut)

Aus dem einen Menü mit zwei Kästen werden Seiten, die euch Schritt für Schritt in den Run führen. Die Crew steht dabei als echte Figuren im Bild, und jede Änderung erscheint sofort bei allen. Wie das aussehen soll, zeigt `fps/build/entwurf/hauptmenue/seiten.webp`. Die Skizzen sind im echten Spielbild gezeichnet, im Spiel selbst ist noch nichts geändert.

### Das Versteck

Die Crew trifft sich auf dem Dach des Hauses gegenüber, 36 m südlich des Meridian Spire und zehn Meter höher als dessen Dach. Durch die Fensterfront seht ihr das echte Gebäude mit Landekreis, Pool, Gala und Glasaufzug, davor ziehen die Leuchtkarpfen vorbei. Der Raum besteht aus alten Containern. Darin stehen ein Planungstisch mit leuchtendem Grundriss, Stadtplan und Pinnwand, eine Lochwand voller Ausrüstung, Fernrohr und Sofa.

Jede Seite ist ein anderer Platz in diesem Raum. Beim Blättern geht die Kamera in etwa einer halben Sekunde hinüber.

| Platz | Seite |
|---|---|
| am Fenster | Startseite, LAN-Runde, Optionen |
| auf dem Teppich in der Mitte | Runner, Ausrüstung und Crew |
| am Planungstisch mit Blick auf den Turm | Mission |
| vor der Lochwand | Training |

### Die Seiten

Grundlage ist deine Liste. **Fett** ist, was ich ergänzt habe.

| Auf der Startseite | 2. Seite | 3. Seite | 4. Seite |
|---|---|---|---|
| Einzelspieler | Runner mit Vorschau, Ausrüstung | Mission, Zugang, Start | – |
| Mehrspieler (LAN) | Hosten, Verbinden, **gefundene Runden, dein Name** | alle Runner und ihre Ausrüstung live, eigene IP, **bereit** | Mission, Zugang, Start |
| Mehrspieler (Steam) | alle Runner und ihre Ausrüstung live, Einladung schicken, **Einladung annehmen, Runden von Freunden, Code, bereit** | Mission, Zugang, Start | – |
| Training | Schießtraining, **Sprungtraining, Die Keycard** | – | – |
| Optionen | **nach Themen sortiert, Vollbild, Tasten, Name** | – | – |
| **Beenden** | – | – | – |

**Runner und Ausrüstung**

- **Vorschau:** Die Figur steht in ihrer wahren Größe im Raum und lässt sich mit der Maus drehen. Kessel reicht Bastion auch hier nur bis zur Brust.
- **Runner wählen:** Unten liegen alle acht Porträts nebeneinander. Vergebene sind abgedunkelt und tragen die Nummer dessen, der sie hat.
- **Ausrüstung wählen:** Alle zwölf Teile stehen auf einmal da. Zeigt auf eins und drückt **Q** oder **C**, wie später im Run. Ein Klick legt es auf den hervorgehobenen Platz, ein zweiter nimmt es wieder heraus. Jeder Runner bringt sein bisheriges Paar als Vorschlag mit.
- **Wer hat was:** Farbpunkte in der Liste zeigen, was die anderen tragen. Unter jeder Figur stehen ihre beiden Teile.

**Crew im LAN und über Steam**

- **Vier Plätze** mit Nummer, Name, Runner, Ausrüstung und Stand. Auf freien Plätzen steht eine durchscheinende neutrale Figur, über Steam lädt ein Klick darauf ein.
- **LAN:** Die eigene Adresse steht groß im Bild und lässt sich kopieren. Bei mehreren, zum Beispiel durch ein VPN, steht die wahrscheinlichste oben.
- **Steam:** Wer die Seite öffnet, hat sofort eine eigene Runde. Rechts stehen der Code, die Freunde, die online sind, und offene Runden zum Beitreten.
- **Bereit** ist, wer zur Missionsseite weitergeht. Wer zurückblättert, wählt wieder.

**Mission**

- **Auftrag:** worum es geht, die vier Bedingungen, was der Tresor verlangt und wovon die Bezahlung abhängt. Wer hinter dem Auftrag steckt, verrät die Seite nicht.
- **Zugang:** alle fünf auf einmal, von oben nach unten wie an der Seilwinde. Dieselben Nummern leuchten draußen am echten Turm. Daneben zeigt eine angezapfte Kamera den gewählten Ort, auf Sparsam als stehendes Bild.
- **Wer entscheidet:** der Host. Alle sehen es sofort und können mit einem Farbpunkt einen anderen Zugang vorschlagen.
- **Start:** Das Kamerabild wächst, bis ihr mittendrin steht. Wählt noch jemand, steht der Name auf dem Knopf, und erst ein zweiter Druck startet trotzdem.

### Was in deiner Liste fehlte

| Lücke | Vorschlag |
|---|---|
| Einer Steam-Runde beitreten | auf der Crew-Seite, so entschieden |
| „Sprungprobe“ und „Training / Die Keycard“ gibt es heute auch | Mit dem Schießtraining unter **Training**, sonst gingen sie verloren |
| Zurück, Beenden und wo man gerade ist | **Esc** geht überall eine Seite zurück, oben steht der Weg |
| Namen im LAN | Einmal eintragen, höchstens 16 Zeichen. Steam bringt den Namen mit. Im Run steht er neben der Nummer über dem Kopf und in der Crew-Liste. |
| Nach dem Run | Heute trennt das Spiel alle. Künftig kehrt die Crew zusammen ins Versteck zurück, mit derselben Auswahl. Der Host kann auch gleich neu starten. |
| Vollbild | fehlt bisher ganz und kommt in die Optionen |
| Übersicht der Tasten | zieht vom Startmenü in die Optionen |
| „Eigene Werte aktiv“ aus `balance.txt` | bleibt auf der Startseite sichtbar |
| Pausenmenü und Abrechnung | bekommen denselben Stil |

### Weitere Verbesserungen

- **Schnell im Run:** Das Spiel merkt sich Runner, Ausrüstung, Zugang und Name. Von der Startseite führt dann dreimal **Eingabe** in den Solo-Run.
- **Runden im LAN finden sich selbst.** Die Adresse tippt nur noch, wer nichts findet.
- **Maus oder Tastatur:** Jede Seite geht vollständig mit beidem, im Stil der Seilwinden-Liste.
- **Klang:** Regen auf dem Dach, summende Reklame, die Stadt, und vom Turm weht leise das Quartett herüber.
- **Im Run** brennt drüben auf dem Dach Licht im Versteck.

### Wenn etwas dazwischenkommt

| Fall | Was passiert |
|---|---|
| Zwei nehmen im selben Moment denselben Runner | Der Host entscheidet nach Eingang. Wer leer ausgeht, behält seinen bisherigen und liest, warum. |
| Dein letzter Runner ist schon vergeben | Du bekommst den nächsten freien und einen Hinweis. |
| Jemand geht | Der Platz wird frei, die anderen machen weiter. |
| Der Host geht | Alle landen auf der Startseite und lesen den Grund. |
| Andere Fassung | Die Runde steht abgeblendet in der Liste. |
| Der Run läuft schon | Wer dazukommt, wählt erst Runner und Ausrüstung und steigt dann ein. |
| Steam läuft nicht | Die Seite erklärt, was zu tun ist. Solo und LAN gehen weiter. |

### Von dir entschieden

1. **Steam:** Einladen und Beitreten liegen auf der Crew-Seite.
2. **Ausrüstung:** frei kombinierbar. „Freie Wahl“ entfällt, ihre neutrale Figur steht künftig auf freien Plätzen.
3. **Runner:** jeder nur einmal pro Crew.
4. **Kulisse:** ein eigenes Versteck.

### Meine Annahmen

Sag Bescheid, wenn du etwas davon anders möchtest:

- Der Host wählt den Zugang für alle, die anderen schlagen nur vor.
- Der Host darf starten, auch wenn noch jemand wählt.
- Das Spiel schlägt nie den Windows-Namen vor. Ohne Eintrag heißt ihr wie bisher „Runner 01“ bis „Runner 04“.
- Das Training läuft mit deinem zuletzt gewählten Runner und wie bisher ohne Ausrüstung.
- Kein Chat, kein Rauswerfen und kein Wechsel des Hosts, wenn er geht.
- Keine Gamepads und keine eigene Tastenbelegung.

### Zusatzideen zum Auswählen

Diese vier sind nicht eingeplant. Nenn mir einfach die Buchstaben.

| | Idee | Was sie bringt | Aufwand |
|---|---|---|---|
| A | Das eigene Paar zahlt sich aus | Mit freier Ausrüstung unterscheiden sich die Runner nur noch in Aussehen und Größe. Wer sein eigenes Paar trägt, bekäme einen kleinen Vorteil, zum Beispiel hackt Kessel schneller. Das verschiebt das Balancing, deshalb lieber erst nach deinem Spieltest. | rund 45 min |
| B | Pinnwand mit euren Runs | Zugang, Fluchtweg, Alert und Nuyen der letzten Runs. So seht ihr, welche der je fünf Wege noch fehlen. | rund 30 min |
| C | Eine Ecke für jeden Runner | Kessels Server, Zephyrs Drohnenwerkbank, Ravns Kreidekreis und für jeden eine eigene Haltung | rund 45 min |
| D | Getrennte Zugänge | Zwei springen ab, zwei kommen als Catering, und ihr trefft euch drinnen. Das ändert den Run selbst und braucht viele Tests. | rund 2 h |

Meine Empfehlung ist **C** gleich beim Bau des Raums.

### Technik

- **Neue Phase vor dem Run:** Heute beginnt die Runde in dem Moment, in dem jemand hostet. Künftig steht zuerst nur die Verbindung. Der Host führt die Liste der Crew und schickt jede Änderung an alle. Erst **Run starten** stellt die Figuren in den Turm.
- **Dateien:** neu `hideout.gd` für den Raum, `menu.gd` für die Seiten auf der Grundlage von `pointer.gd`, `crew.gd` für Auswahl und Bereitschaft, `finder.gd` für die Suche im LAN. `ui.gd`, `loadout.gd` und `rounds.gd` geben ihre Kästen ab und behalten ihre Funktionen.
- **Tests:** 34 von 40 Testdateien starten Runden direkt über den Code. Dieser Weg bleibt erhalten, sonst müssten alle umgeschrieben werden.
- **Suche im LAN:** Ein kleines Paket pro Sekunde mit Name, Belegung und Fassung, nur im eigenen Netz und nur, solange die Runde offen ist.
- **Flugwege:** Die Skycabs der Gäste fliegen auf ihrer Bahn mehr als 12 m entfernt vorbei. Für Veyraths Flug zählt das Dach künftig mit dem Versteck darauf.
- **Alle brauchen die neue ZIP**, wie bei jeder Änderung.

Ein grober Nachbau des Raums am echten Ort kostet kaum mehr als das heutige Menü. Gemessen bei 1600 × 900, Rechenzeit der Grafik je Bild:

| Bild | Prozessorgrafik, Sparsam | RTX 4080, Hoch |
|---|---|---|
| heutiges Menü | 21,5 ms | 1,6 ms |
| Startseite | 21,8 ms | 1,5 ms |
| Crew mit vier Figuren | 23,8 ms | 2,2 ms |
| Mission | 20,3 ms | 1,5 ms |

Den Raum aufzubauen dauerte 5 ms, vier Figuren 13 ms. Das zweite Bild der angezapften Kamera ist noch nicht mitgerechnet.

### Bau in drei Teilen

| Teil | Inhalt | Danach | Dauer |
|---|---|---|---|
| 1 | Versteck, Startseite, Runner, Mission, Training, Optionen mit Vollbild | Solo ist fertig. LAN und Steam starten noch wie heute. | 1,5 bis 2 h |
| 2 | Crew im LAN und über Steam: live, bereit, gemeinsamer Start, Suche im LAN | Alle Wege deiner Liste gehen. | rund 1,5 h |
| 3 | Gemeinsame Rückkehr nach dem Run, Pausenmenü, Abrechnung, Namen im Run, Klang, ganze Testreihe, README und Paket | fertig | rund 1 h |

Die Zeiten sind meine eigenen, geschätzt nach den bisherigen Etappen. Nach jedem Teil könnt ihr spielen.

**Fertig ist es, wenn**

- ein Solo-Run nach dreimal **Eingabe** beginnt,
- jede Seite allein mit der Maus und allein mit der Tastatur geht,
- bei vier Fenstern auf einem PC jede Änderung nach höchstens 0,2 s bei allen steht,
- von zwei gleichzeitigen Griffen nach demselben Runner genau einer gelingt,
- eine Crew zwei Runs hintereinander spielt, ohne sich neu zu verbinden,
- alle Texte bei 1280 × 720 lesbar sind und die alten Tests bestehen.

Die Runde zwischen zwei Steam-Konten könnt weiterhin nur ihr prüfen.

## Risiken

| Risiko | Gegenmaßnahme |
|---|---|
| Zu langsam auf schwacher Grafik | Stufe Sparsam, Messung am Ende jeder Etappe. In der Gala bleibt kaum Reserve, deshalb haben Kellner, Quartett und Verkehr dort einfache Formen. Das Referenzgerät musst du testen, ich habe keinen Zugriff darauf. |
| Auf AMD-Prozessorgrafik bricht etwa jeder zehnte Start ab | Das war schon vor Etappe 10 so. Mit Vulkan verliert der Treiber in den ersten Sekunden die Verbindung zur Grafik, bei der fertigen EXE in 2 von 26 Starts. Mit Direct3D 12 liefen alle 50 Starts durch, auf der Prozessorgrafik genauso schnell. Umgestellt ist noch nichts. Bis dahin hilft ein zweiter Start oder `Feuerprobe.exe --rendering-driver d3d12`. |
| Spiegel zeichnen den Raum ein zweites Mal | nur der nächste sichtbare Spiegel rechnet, in Sparsam ein ruhiges Bild |
| Licht verschiebt den Schwierigkeitsgrad | Normales Licht entspricht den Regeln vor Etappe 4. Die Sichtweiten stehen in `balance.gd` und warten auf deinen Spieltest. |
| Springen öffnet ungewollte Abkürzungen | Ein Test vergleicht alle erreichbaren Orte vorher und nachher und läuft jetzt immer mit. Zwei neue Wege warten auf deine Entscheidung, siehe Etappe 12. |
| Steam zwischen zwei Konten ist ungetestet | Anmeldung, Raum und Übertragung laufen auf einem PC mit der echten Bibliothek. Klappt der Beitritt bei euch nicht, reicht mir der Satz, den das Spiel dann zeigt. Das LAN bleibt als Ausweg. |
| Die Kennung 480 gehört Valve | nur für private Runden, vor einer Veröffentlichung eine eigene |
| Röcke und Umhänge ragen durch Wände oder Möbel | Beinen und Körper weichen sie aus, Wänden und Möbeln nicht. In engen Ecken kann deshalb Stoff hindurchragen. Stört es irgendwo, markiere die Stelle mit M. |
| Der Plan verrät das Easter Egg | Dieses Repo ist öffentlich. Vor dem nächsten Push entscheidest du, ob der Abschnitt darin bleibt oder nur auf deinem PC liegt. |
| Namen aus „Das Schwarze Auge“ | Wie Shadowrun gehört diese Welt einem Verlag. Das Spiel bleibt privat und ohne Verkauf. Ein Hinweis steht in der Lizenzdatei des Pakets, nicht im README, damit er nichts verrät. |
| Das neue Menü ändert den Start aller gemeinsamen Runden | Der bisherige direkte Start bleibt im Code erhalten und wird weiter geprüft. Gebaut wird in drei Teilen, jeder ist für sich spielbar. |
| Schulterkamera stört in engen Räumen | automatischer Wechsel in die Ego-Sicht, V schaltet jederzeit um |

## Nicht enthalten

Realistische Grafik, gekaufte Modelle, aufgenommene Stimmen, Speicherstände, Manabarriere, begrenzte scharfe Munition und eine Übersichtskarte.
