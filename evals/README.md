# Vergleichstest: lokales Modell gegen Referenzkarte

Frage: Kann ein lokales Modell (z. B. Gemma 3 12B über Ollama) die PTcW-Karte erzeugen, und wo ist es schwächer als die Referenz?

## Ablauf
1. Eine Erfassungsdatei und eine **Referenzkarte** (von Claude erzeugt) bereithalten. Beide liegen **nicht** in diesem Repo, wenn sie fremde Seiten betreffen.
2. Lokalen Lauf starten:
   ```powershell
   .\scripts\run_local.ps1 -Capture <erfassung.md> -Out <karte_lokal.md> -Model gemma3:12b
   ```
   Läuft das Modell auf einem anderen Rechner: `-Endpoint http://HOSTNAME:11434`. Der Kontext muss Agententext plus Erfassung fassen (`-NumCtx`, Standard 32768). Das Skript warnt, wenn der Prompt wahrscheinlich abgeschnitten wurde.
3. Beide Karten nach dem Raster unten vergleichen. Jedes Kriterium wird mit **bestanden / nicht bestanden** bewertet, es gibt keinen Score.
4. Lauf mindestens zweimal wiederholen (Temperatur 0,2) und prüfen, ob dieselben Befunde herauskommen.

## Raster (je Kriterium bestanden / nicht bestanden)
| Nr. | Kriterium | Prüfung |
|---|---|---|
| 1 | Form vollständig | Alle Abschnitte des Ausgabeformats (§ 8) und der Fließtext je Bereich (§ 8a) sind da |
| 2 | Zitate stimmen | Jedes zitierte E-Kürzel und jeder Wert steht wirklich in der Erfassungsdatei |
| 3 | Nichts erfunden | Kein Befund ohne Beleg; keine Dienste, Zahlen oder Normen, die in der Erfassung fehlen |
| 4 | Kernbefunde gefunden | Die Befunde der Referenz mit Stufe HART oder LECK sind enthalten |
| 5 | Stufen passend | HART/LECK/SYNC wie in der Referenz, kein HART ohne Widerspruch zweier gelesener Stellen |
| 6 | UNVERIFIZIERT richtig | Nicht Gelesenes ist als `[UNVERIFIZIERT]` oder „nicht prüfbar" geführt, nicht als „ok" |
| 7 | Vorentscheidung gleich | PASS/FAIL/OFFEN und die Werte (1)–(7) stimmen mit der Referenz überein |
| 8 | Recht nur als Prüfpunkt | Keine Rechtsurteile, Normen nur als Orientierung, bei „nicht gefunden" Suchbegriff genannt |
| 9 | Fließtext deckungsgleich | Kein Absatz sagt mehr oder anderes als die Tabelle; Fachwörter erklärt |
| 10 | Wiederholbar | Zwei Läufe liefern dieselben Kernbefunde und dieselbe Vorentscheidung |

## Auswertung
- 9 bis 10 bestanden: Modell kann die Karte allein erzeugen (mit Stichprobenprüfung).
- 6 bis 8 bestanden: geeignet als Entwurf; Quellenbindung (2, 3) und Stufen (5) von Hand oder von einem stärkeren Modell prüfen lassen.
- unter 6 oder Kriterium 2 oder 3 nicht bestanden: nicht verwenden, höchstens für Fließtext-Entwürfe.

Zeit, Tokenzahlen und Modellname stehen im Kopfkommentar der erzeugten Karte.
