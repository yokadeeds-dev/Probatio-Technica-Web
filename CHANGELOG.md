# Changelog

## v1.6.2 – 2026-12-04
Stimmigkeit nach dem Systemaudit 2026-12-01 (Befunde A3 und A8), keine neue Prüfregel. Die MODUS-Zeile der Ausgabe nennt EXT. Die Vorentscheidung zählt die Bedingungen (1)–(7), wie § 6 sie definiert. Die Livegang-Pflichtliste hat 11 Punkte, wie § 3.7 sie aufzählt. Die Regeln 19 und 20 stehen in Reihenfolge. Die Rückfrage in § 0 endet mit A/B-Auswahl statt „Bestätige oder korrigiere". Gefunden hat das `~/.claude/scripts/check-agents.ps1` (R2).

## v1.6.1 – 2026-11-27
Regel 20: Zitate, Fehlwörter und Kontextzeilen nur mit ganzen Wörtern. Die lokale Sprachprüfung schneidet an Wortgrenzen und gibt Fehlwörter ganz aus. Neu: `scripts/md_zu_html.mjs` wandelt einen Markdown-Bericht in eine HTML-Datei mit echten Tabellen (große Schrift, hoher Kontrast, heller und dunkler Modus, druckfreundlich).

## v1.6.0 – 2026-11-27
Datenweg-Modus OFFEN oder LOKAL (§ 7a) als Suffix am Prüfmodus (`PTcW:EXT:LOKAL`): eigene Seiten und öffentliche Inhalte normal (OFFEN), Fremdplattformen, Login-Bereiche und geschützte oder personenbezogene Inhalte lokal (LOKAL, nur D0 und D4 an ein Cloud-Modell). Hilfsskripte: `holen_text.mjs` (Text lokal aus angemeldetem Chrome holen, nur Zählwerte ausgeben), `sprachpruefung_lokal.ps1` (Fehlerliste ohne Modell nach Glossar), `lh_ableiten.ps1` (nur Lighthouse-Kennzahlen), `header_scan.mjs` (Header ja/nein).

## v1.5.0 – 2026-11-27
Prüfprotokoll der Datenwege (§ 8b, Regel 18): Datenklassen D0 bis D4, Datenwege-Plan vor dem Start, Feld „eigene Wirkung" der Prüfung, offene Löschpunkte; Protokolldatei über `scripts/log_run.ps1` (lokal, nicht im Repo). Rechtliche Quellenbindung mit Belegstufen P/S/E (Regel 19) und Korrekturen am Internetrecht-Raster (§ 2.9): Drittinhalte nach Art. 6 DSGVO statt § 25 TDDDG, Local-Storage nach § 25, BFSG-Informationen statt „Barrierefreiheitserklärung" für private Anbieter, keine Norm für Sicherheits-Header, Wortlaut vor Beschreibung bei AGB, keine feste Zwei-Klick-Regel beim Impressum, dynamisch eingebettete Inhalte nicht als „leer" werten.

## v1.4.0 – 2026-11-27
Fließtext-Erklärung zu jedem geprüften Bereich (§ 8a, Regel 17): was gefunden wurde (mit Beleg), was es bedeutet, wie sicher es ist, was zu tun ist. Bereiche ohne Befund oder ohne Quelle mit je einem Satz. Kein neuer Befund im Fließtext, Abgleich gegen die Karte in der Selbst-Falsifikation.

## v1.3.0 – 2026-11-27
Neue Querachse Internetrecht (§ 2.9): Anbieterkennzeichnung, Verbraucherverträge im Netz, AGB-Auffälligkeiten, Barrierefreiheitsgesetz, Urheber-/Lizenzrecht, Werberecht, Plattform- und KI-Pflichten. Haftungsausschluss ausdrücklich keine Pflicht. Befundregeln mit Rechtsstand-Vorbehalt, Vorentscheidung (7), Livegang-Liste um AGB und Widerruf ergänzt. Zeichenkodierung der Genealogie-Zeilen v1.1 und v1.2 repariert.

## v1.2.0 – 2026-11-27
Erfassung für EXT erweitert (Speicher-Schlüsselnamen, Inhaltssprache, Sitemap-Inhalt, doppelter TTFB, Sichtbarkeitsprüfung für FCP/LCP); Verankerung von Datenflüssen geklärt; Stütze ohne Plan im Modus EXT; drei Fälle bei Pflichtseiten; Korrekturort nach Herkunft der Sicherheits-Header.

## v1.1.0 – 2026-11-27
Modus EXT, dritter Wert „nicht beurteilt" und Ergebnis OFFEN, Belegklasse T für Fremderfassung, Regel für Sicherheits-Header, Livegang-Liste mit „von außen prüfbar", Feld NICHT PRÜFBAR.

## v1.0.0 – 2026-11-27
Erste Fassung, abgeleitet aus PTc v1.1: Web-Ebenen, Querachsen 2.1–2.8, Livegang-Pflichtliste, Vorentscheidung mit Datenfluss-Bedingung.
