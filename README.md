# Wartungsplan

[![tests](https://github.com/kola8513/wartungsplandemo/actions/workflows/tests.yml/badge.svg)](https://github.com/kola8513/wartungsplandemo/actions/workflows/tests.yml)

> Wartungsplan is a web application (R Shiny + PostgreSQL)
> that replaces paper maintenance lists in a medical laboratory. Staff tick off
> each instrument's tasks due today or record why a task was not done; the app
> shows overdue tasks, a monthly overview and exports the month as a PDF, with a
> complete audit trail. Try the demo without login:
> <https://kc.uol.de/wartungsplandemo> · Here is the Guide for readers:
> [English](www/wartungsplan-demo-guide-en.pdf),
> [Deutsch](www/wartungsplan-demo-anleitung.pdf). The user interface is in German.

## Überblick

**Wartungsplan** ist eine webbasierte Anwendung zur digitalen Verwaltung und Dokumentation von Wartungsaufgaben in der **Labormedizin**.

Die Anwendung unterstützt Labore dabei, Geräte, Wartungsintervalle und anstehende Aufgaben zentral zu verwalten und Wartungsprozesse übersichtlich zu dokumentieren.

**Live-Demo:**
https://kc.uol.de/wartungsplandemo

---

## Problem

In medizinischen Laboren werden Wartungsaufgaben häufig über verschiedene Dokumente und teilweise papierbasiert organisiert. Dadurch können Informationen schwer auffindbar sein und der Überblick über anstehende Aufgaben kann verloren gehen.

Wartungsplan verfolgt das Ziel, diesen Prozess in einer zentralen digitalen Anwendung abzubilden.

Die Anwendung unterstützt dabei insbesondere:

* die Übersicht über vorhandene Geräte
* die Planung und Dokumentation von Wartungsaufgaben
* die Verwaltung von Wartungsintervallen
* die Nachvollziehbarkeit (wer hat was wann erledigt, Änderungsprotokoll)
* die strukturierte Dokumentation von Wartungsarbeiten

---

## Hauptfunktionen

* **Geräte- und Wartungsübersicht**
  Übersicht über Geräte, Wartungsintervalle und anstehende Aufgaben.

* **Digitale Aufgabenverwaltung**
  Wartungsaufgaben können direkt in der Anwendung bearbeitet und dokumentiert werden.

* **Rollen**
  Mitarbeitende dokumentieren ihre Wartungen; Administratorinnen und Administratoren pflegen zusätzlich Aufgaben und Benutzer. Jeder Eintrag trägt das Kürzel der Person, die ihn gemacht hat.

* **Automatische Speicherung**
  Änderungen werden automatisch gespeichert.

* **Strukturierte Dokumentation**
  Wartungsinformationen können zentral erfasst und für den weiteren Prozess verwendet werden.

* 💬 **Feedback und Verbesserungsvorschläge**
  Nutzer können Probleme oder Verbesserungsvorschläge direkt über die Anwendung melden.

---

## Technischer Stack

* **R Shiny** – Entwicklung der webbasierten Benutzeroberfläche und Anwendungslogik
* **R** – Datenverarbeitung und Anwendungslogik
* **PostgreSQL** – Speicherung und Verwaltung der Daten
* **AdminLTE** – Benutzeroberfläche
* **Git / GitHub** – Versionsverwaltung und Zusammenarbeit

---

## Entwicklung

Das Projekt wurde aus einem konkreten Bedarf im Laborumfeld entwickelt.

Der Entwicklungsprozess umfasst:

```text
Problem im Arbeitsalltag
        ↓
Anforderungen mit Nutzern besprechen
        ↓
Konzeption des Workflows
        ↓
Entwicklung der Anwendung
        ↓
Testen mit Nutzern
        ↓
Feedback und Verbesserung
        ↓
Bereitstellung und laufende Weiterentwicklung
```

Ein wichtiger Teil des Projekts ist dabei die enge Zusammenarbeit mit den späteren Nutzerinnen und Nutzern. Anforderungen aus dem Laboralltag werden zunächst analysiert und anschließend in digitale Funktionen und Workflows übersetzt.

---

## Projektziel

Das langfristige Ziel ist eine digitale und zentral verwaltbare Lösung für Wartungsprozesse in medizinischen Laboren.

Dadurch sollen Wartungsaufgaben transparenter organisiert, Prozesse vereinfacht und die tägliche Arbeit der Mitarbeitenden unterstützt werden.

---

## Aufbau dieses Repositorys

Dieses Repository ist die **öffentliche Fassung** der App, wie sie in der Demo
läuft. Sie ist aus der Laborversion des Zentrallabors hervorgegangen (dort
eine einzelne Datei) und in Module aufgeteilt: `R/00_config.R` …
`R/07_table_helpers.R` und `app.R` enthalten die App, `R/08_demo.R` und
`R/09_demo_server.R` die Demo-Schicht (Anmeldung entfällt, synthetische Daten,
tägliches Zurücksetzen). Die interne Laborversion (mit Test- und
Produktivumgebung) wird getrennt gepflegt; Verbesserungen fließen in diese
öffentliche Fassung ein. In der Demo sind einige
Geräte ausgeblendet, damit sie übersichtlich bleibt; ihre Vorlagen stehen
trotzdem im Code. Details: [docs/DEMO.md](docs/DEMO.md).

---

## Dokumentation

| Dokument | Inhalt |
|---|---|
| [Anleitung zur Demo (PDF)](www/wartungsplan-demo-anleitung.pdf) · [Guide (English, PDF)](www/wartungsplan-demo-guide-en.pdf) | Für Leserinnen und Leser: Rundgang, Verwaltung, eigener Wartungsplan |
| [docs/TECHNICAL_DOCUMENTATION.md](docs/TECHNICAL_DOCUMENTATION.md) | Aufbau, Module, Datenmodell, Fälligkeitslogik (englisch) |
| [docs/DEMO.md](docs/DEMO.md) | Demo-Version und Erzeugung der synthetischen Daten (englisch) |
| [docs/TESTING.md](docs/TESTING.md) | Tests ausführen und erweitern (englisch) |

---

## Lokal starten

Dieser Code startet immer als **Demo**: ohne Anmeldung, mit fiktiven Daten, die
täglich neu erzeugt werden. Voraussetzungen: R ≥ 4.5 und eine **eigene, leere**
PostgreSQL-Datenbank, deren Name auf `_demo` endet, mit einem Datenbankbenutzer,
der kein Superuser ist.

> **Achtung:** Beim täglichen Zurücksetzen löscht die Demo alle Tabellen dieser
> Datenbank. Nie eine Datenbank mit echten Daten verwenden.

```r
renv::restore()                  # Paketversionen aus renv.lock
# Zugangsdaten in ~/.Renviron (nie ins Repository), dann R neu starten:
#   Demo_DB_NAME=wartungsplan_demo  Demo_DB_HOST=localhost  Demo_DB_PORT=5432
#   Demo_DB_USER=…  Demo_DB_PASSWORD=…
shiny::runApp()
```

Tabellen und Beispieldaten werden beim ersten Start automatisch angelegt.

### Für das eigene Labor anpassen

Die Geräte des Zentrallabors Oldenburg sind im Code hinterlegt; eine
Geräteverwaltung in der Oberfläche gibt es noch nicht. So lässt sich die Demo
mit eigenen Geräten ausprobieren:

1. Geräte (Kennung und Name) in `ensure_schema()` (`R/03_database.R`) festlegen.
2. Je Gerät eine Aufgabenvorlage in `build_initial_table()` (`R/04_device_templates.R`):
   eine Zeile je Wartungsabschnitt (z. B. „Täglich“, „Wöchentlich (Mittwoch)“,
   „Monatlich“), darunter die Aufgaben. Die Abschnittsnamen bestimmen die Fälligkeit.
3. Gruppierung auf der Startseite in den Listen `arbeitsplaetze` (`app.R`) anpassen.

Ein Betrieb mit Anmeldung und dauerhaften Daten (ohne Demo-Schicht `R/08`,
`R/09`) ist in dieser Fassung noch nicht vorgesehen. Bei Interesse bitte ein
Issue auf GitHub anlegen. Details zur Bedienung: Abschnitt 4 der
[Anleitung zur Demo](www/wartungsplan-demo-anleitung.pdf).

---

## Tests

Die Kernregel der App – *jede Aufgabe ist genau an den richtigen Tagen fällig* –
wird automatisch geprüft: Für jeden Zeitplan jedes Geräts und jeden Tag über zwei
Jahre wird die Fälligkeitslogik der App mit einer unabhängigen Referenz
verglichen. Weitere Tests decken Datums- und Feiertagslogik, Gerätepläne,
Einträge, Bemerkungen, Änderungsprotokoll, PDF-Export und die synthetischen
Demo-Daten ab (rund 2.980 Prüfungen, keine Datenbank nötig).

```r
install.packages(c("testthat", "withr"))   # einmalig, nur für die Tests
```

```bash
Rscript tests/run_tests.R
```

Die Tests laufen bei jeder Änderung automatisch über GitHub Actions.

---

## Sicherheit und Datenschutz

Zugangsdaten stehen nie im Code, sondern in Umgebungsvariablen. Repository und
Demo enthalten keine echten Labordaten. Sicherheitsprobleme bitte vertraulich
melden: [SECURITY.md](SECURITY.md).

---

## Zitieren

Siehe [CITATION.cff](CITATION.cff) („Cite this repository“ auf GitHub).

---

## Zukünftige Erweiterungen

Geplante Weiterentwicklungen umfassen unter anderem:

* **Auswertungen über längere Zeiträume**
* **Erweiterte Geräteverwaltung und Schnittstellen**
* **„Arbeitstäglich“ als echter Zeitplan, Feiertage bei Monats-/Quartalsterminen**
* **AI / Predictive Maintenance**

---

## Hinweis

Dieses Repository dient zur Dokumentation und Demonstration des Projekts. Produktive Daten, Zugangsdaten oder vertrauliche Informationen aus dem klinischen Umfeld gehören nicht in ein öffentliches Repository.
