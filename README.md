# Probatio Technica Web (PTcW)

Nur lesendes Prüfwerkzeug für Webseiten und Web-Apps, als Claude-Code-Subagent. PTcW prüft einen Plan oder eine teilweise umgesetzte Fassung (statische Seite, CMS, Shop, Frontend + API + DB) vom einzelnen Seitenelement bis zum laufenden Betrieb und liefert PASS/FAIL/OFFEN mit einer konkreten Korrekturliste. Keine Punktzahl, keine Rechtsberatung.

- **Ebenen:** Element · Seite/Route · Schnittstelle · laufende Seite · Plan/Meta
- **Querachsen:** Nebenläufigkeit · Lebenszyklus (inkl. Deploy/Cache) · Ressourcen (Core Web Vitals, Bundle, Server, Kosten) · Fehlerarten
- **Web-Achsen:** Sicherheit (OWASP) · Datenschutz (DSGVO-Prüfpunkte) · Internetrecht (Prüfpunkte, z. B. Impressum, Widerruf, AGB, BFSG) · Barrierefreiheit (WCAG 2.2 AA) · Auffindbarkeit
- **Werkzeuge:** Schnittstellen-Matrix · Plan gegen Ist · Zustandspfade · Livegang-Pflichtliste
- **Quellen-Bindung:** jede Aussage trägt eine Belegklasse (verankert, Selbstauskunft, Test/Messung, unverifiziert)
- **Fließtext je Bereich:** zu jedem geprüften Bereich ein kurzer Absatz in einfachen Worten (was gefunden, was es bedeutet, wie sicher, was zu tun ist)

Abgeleitet aus [Probatio Technica (PTc)](https://github.com/yokadeeds-dev/Probatio-Technica), eigenständig für Web-Projekte.

## Benutzung

```powershell
.\scripts\deploy.ps1   # nach ~/.claude/agents/ptc-web.md kopieren (mit Backup)
```

In Claude Code als Subagent `ptc-web`:

| Befehl | Wann |
|---|---|
| `PTcW:PLAN <Plan>` | Plan fertig, Umsetzung nicht begonnen |
| `PTcW:IST <Plan/Repo>` | mitten in der Umsetzung oder vor Livegang |
| `PTcW:EXT <Erfassungsdatei>` | Seite ohne Plan/Code, nur von außen erfasst |
| `PTcW:VERIFY <Karte>` | Befunde einer bestehenden Karte nachprüfen |
| `PTcW:LITE <Plan/Repo>` | statische Seite, Landingpage, kleiner Plan (Default) |

PTcW misst nicht selbst (Lighthouse, axe, Header-Scanner laufen separat) und liest keine `.env`-Dateien.

## Datenweg-Modus: OFFEN oder LOKAL
Zusätzlich zum Prüfmodus wählst du, wohin die Daten dürfen: `PTcW:EXT:OFFEN` für die eigene Seite oder rein öffentliche Inhalte, `PTcW:EXT:LOKAL` für Fremdplattformen, Login-Bereiche, geschützte oder personenbezogene Inhalte. Im Modus LOKAL bleiben Rohdaten in einem Ordner `roh`; ein Cloud-Modell sieht nur Ableitungen (Fehlerlisten, Kennzahlen). Die Hilfsskripte dafür:

| Skript | Aufgabe |
|---|---|
| `scripts/holen_text.mjs` | Seitentext aus einem angemeldeten Chrome (Debug-Port) lokal holen, nur Zählwerte ausgeben |
| `scripts/sprachpruefung_lokal.ps1` | Fehlerliste nach Glossar und Mustern, ohne Modell |
| `scripts/lh_ableiten.ps1` | aus Lighthouse-Berichten nur Kennzahlen ableiten |
| `scripts/header_scan.mjs` | Sicherheits-Header ja/nein, ohne Werte |

Das Glossar mit den Fehlmustern liegt außerhalb des Repos.

## Protokoll der Datenwege
Jede Karte endet mit einem Block „Prüfprotokoll": welches Werkzeug lief, welche Datenklasse (D0 öffentlich bis D4 eigene Befunde) wohin ging, welches Modell die Daten gesehen hat, was die Prüfung selbst an der geprüften Seite ausgelöst hat und was noch zu löschen ist. Den Block übernimmt der Aufrufer in die lokale Protokolldatei:

```powershell
.\scripts\log_run.ps1 -InputFile entry.json   # Vorlage: scripts\log_entry.example.json
.\scripts\log_run.ps1 -Show                   # letzte Einträge anzeigen
```

Das Protokoll liegt unter `logs/ptcw/` und ist nicht im Repo (`.gitignore`). Es enthält nie Inhalte, Zugangsdaten oder personenbezogene Werte.

## Haftungshinweis
PTcW liefert Prüfpunkte, keine Rechtsberatung und keine Garantie für Vollständigkeit oder Richtigkeit. Rechtliche Hinweise (Datenschutz, Internetrecht, Barrierefreiheit) nennen Normen als Orientierung, der Rechtsstand kann sich geändert haben. Befunde sind vor einer Entscheidung selbst oder von Fachleuten zu prüfen. Nutzung auf eigene Verantwortung.

## Dateien

| Pfad | Inhalt |
|---|---|
| `agent/ptc-web.md` | maßgebliche Fassung des Agenten (Anleitung und Spezifikation zugleich) |
| `scripts/deploy.ps1` | kopiert nach `~/.claude/agents/ptc-web.md`, vorher Backup |
| `CHANGELOG.md` | Versionen |

Autor: Yoka
