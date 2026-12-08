# =============================================================================
# 00_config.R
# Packages, application version, release history and global options.
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# =============================================================================

options(encoding = "UTF-8")

# ---- packages ----
library(shiny)
library(shinydashboard)
library(shinydashboardPlus)
library(fresh)
library(shinyjs)
library(rhandsontable)
# Hinweis: rmarkdown / knitr / kableExtra / pdftools werden nicht mehr
# benoetigt. Der PDF-Export erfolgt seit Version 1.5.0 direkt ueber
# cairo_pdf (siehe render_wartungsplan_pdf), also ohne LaTeX und ohne
# .Rmd-Vorlage.
library(digest)
library(DBI)
library(RPostgres)
library(jsonlite)
library(bcrypt)
library(dplyr)
library(stringr)

options(encoding = "UTF-8")

# ---- Anwendungsversion ------------------------------------------------------
# Single source of truth for the version shown on the login page, in the
# sidebar and stamped into every audit-log row. Bump this on each release and
# add a matching entry to CHANGELOG.md.
APP_VERSION <- "1.13.0"

# ---- Links im Hilfe-Menue "?" (wie ReferenceRangeR) ---------------------------
# An einer Stelle gepflegt: Kopfleiste (Menue "?") und Fusszeile nutzen sie.
# Die Dokumentation liegt als PDF im www/-Ordner der App und wird zusammen mit
# app.R ausgeliefert -- bei Aenderungen am Handbuch die PDF ersetzen.
WP_DOC_PDF <- "wartungsplan-handbuch.pdf"
WP_GITHUB  <- "https://github.com/kola8513/wartungsplandemo"
WP_PRIVACY <- "https://uol.de/datenschutzerklaerung"
WP_IMPRINT <- "https://kc.uol.de/disclaimer/"
APP_RELEASE_DATE <- "2026-12-08"

# ---- Release-Historie -------------------------------------------------------
# Gespiegelt aus CHANGELOG.md. Wird beim Start in das Änderungsprotokoll
# geschrieben, damit dort neben den fachlichen Änderungen auch nachvollziehbar
# ist, welcher Programmstand wann produktiv ging -- vergleichbar mit der
# Commit-/Release-Historie auf GitHub.
#
# Bei einem neuen Release: hier einen Eintrag ergänzen, APP_VERSION erhöhen
# und denselben Abschnitt in CHANGELOG.md pflegen.
APP_RELEASES <- list(
  list(
    version = "1.13.0", date = "2026-12-08",
    title   = "Logo und Gerätebilder in der App hochladen",
    changes = c(
      "Neu: Seite „Kopf-/Fußzeile“ – eigenes Logo hochladen (PNG oder JPEG, höchstens 1 MB) und „Standard-Logo wiederherstellen“. Das Eingabefeld für einen Dateipfad in www/ entfällt.",
      "Neu: Gerätebild hochladen oder entfernen – auf der Seite „Kopf-/Fußzeile“ und beim Gerät unter „Geräte-Informationen & Bild“ (nur Admins). Bisher mussten Bilder von Hand in www/uploads/ abgelegt werden.",
      "Behoben: „Logo-Pfad speichern“ brach mit „Parameter 3 does not have length 1“ ab.",
      "Bilder werden in der Datenbank gespeichert; jede Änderung steht im Änderungsprotokoll (bild.logo, bild.geraet)."
    )
  ),
  list(
    version = "1.12.0", date = "2026-12-07",
    title   = "Interne Angaben aus dem Programmcode entfernt",
    changes = c(
      "Geändert: Ansprechpersonen auf der Anmeldeseite und in zwei Hinweisen, die beim Start angelegten Admins und die Freigabe der Seite „Kopf-/Fußzeile“ stehen nicht mehr im Programmcode, sondern in der .Renviron des Servers (WP_ADMIN_CONTACT, WP_SEED_ADMINS, WP_LAYOUT_EDITORS). Für das Labor ändert sich nichts, sobald diese Zeilen eingetragen sind.",
      "Geändert: Vorlage Sysmex XQ-320 – „(Tel. siehe Aushang)“ statt interner Telefonnummern. Gespeicherte Pläne behalten ihre Texte.",
      "Geändert: Link „GitHub“ im Hilfe-Menü zeigt auf das neue öffentliche Repository."
    )
  ),
  list(
    version = "1.11.2", date = "2026-11-26",
    title   = "Nachtrag überschreibt keine Häkchen von Kolleginnen mehr",
    changes = c(
      "Behoben: Wer einen Nachtrag gespeichert hat, hat alle schon abgehakten Aufgaben dieses Tages mit dem eigenen Kürzel überschrieben (z. B. wurde „✓ (abe)“ zu „✓ (kmu)“). Bereits erledigte Aufgaben behalten jetzt ihr Kürzel; der Nachtrag trägt nur noch neue Einträge ein."
    )
  ),
  list(
    version = "1.11.1", date = "2026-11-24",
    title   = "PDF mit vollständigen Aufgaben, deutlichere Farben in der Monatsübersicht",
    changes = c(
      "Behoben: Im PDF der Monatsübersicht wurden lange Aufgaben nach etwa 56 Zeichen mit „…“ abgeschnitten (z. B. die QC-Validierungen der Ambulanzen). Der Text steht jetzt vollständig da, bei Bedarf auf zwei oder drei Zeilen.",
      "Geändert: Die Farben für fällige Tage in der Monatsübersicht und in der Legende sind kräftiger (vorher kaum zu sehen). Fällige Tage haben zusätzlich unten einen Balken in der Farbe der Rubrik; die Legende benutzt genau dieselben Farben wie die Tabelle.",
      "Behoben: COBAS Pro I/II – „Zuletzt getauscht am“ (Elektrodenaustausch) speicherte statt des eingegebenen Tages den nächsten Mittwoch (Tausch am So 22.11. → 25.11., in der Zukunft) und ließ sich nicht korrigieren. Jetzt wird der eingegebene Tag gespeichert; Daten in der Zukunft werden abgewiesen. Der nächste Termin bleibt ein Mittwoch.",
      "Behoben: Nach dem Speichern der Seriennummern verlor die Monatsübersicht die Fälligkeitsfarben bis zum nächsten Gerätewechsel."
    )
  ),
  list(
    version = "1.11.0", date = "2026-11-23",
    title   = "Ambulanz-Kontrollen am Wochenende automatisch WE, CS-Bestellung zusammengefasst",
    changes = c(
      "Neu: Die QC-Validierungen der Ambulanzen (MVZ Del, Tag.Kli. Onko, Kikra) am Sysmex XQ-320 werden an Samstagen und Sonntagen automatisch mit „WE“ eingetragen (Rückmeldung Hämatologie: die Ambulanzen sind am Wochenende geschlossen).",
      "Geändert: CS 1 und CS 2 – die Bestellung am Montag steht nur noch einmal, als „Bestellung Verbrauchsmaterial“ bei CS 1. „Montags Bestellung“ (CS 1) und die Bestellung bei CS 2 entfallen.",
      "Geändert: Der Kalender neben den täglichen Aufgaben zeigt beim Darüberfahren, welche Aufgaben an dem Tag fällig sind und zu welchem Gerät sie gehören (z. B. PFA, Cobas u411, MC1, Multiplate); „Nächste Termine“ nennt die Geräte.",
      "Entfernt: Das Fenster „Offene Wartungsaufgaben heute“ erscheint nicht mehr automatisch nach der Anmeldung. Über die Kacheln der Startseite ist es weiterhin erreichbar."
    )
  ),
  list(
    version = "1.10.0", date = "2026-11-23",
    title   = "Tägliche Aufgaben: Knöpfe Erledigt/Nicht erledigt mit „Ändern“, Kalender daneben",
    changes = c(
      "Neu: Neben den täglichen Aufgaben stehen der Fortschritt von heute („3 von 14 erledigt“), ein Monatskalender mit den Wartungsterminen des Geräts (wöchentlich blau, monatlich lila, 14-tägig indigo, quartalsweise braun; zwei Farben = zwei Wartungen am selben Tag) und die nächsten Termine.",
      "Geändert: „Erledigt“ und „Nicht erledigt“ sind jetzt zwei gleich große Knöpfe. Die Wahl wird farbig markiert, der andere Knopf wird grau und schaltet mit einem Klick um.",
      "Geändert: Farben nach Wartungsart, überall gleich (Kalender, Tagesliste, Monatsübersicht): wöchentlich blau, 14-tägig indigo, monatlich lila, quartalsweise braun. Grün steht nur noch für erledigt, Gelb wird nicht mehr für „fällig“ benutzt (Ampel im Labor).",
      "Geändert: Tägliche Aufgaben kompakter – Aufgabe und Knöpfe in einer Zeile, Kalender direkt rechts daneben.",
      "Geändert: Monatsübersicht ist reine Anzeige (Eingaben dort wurden nie gespeichert), alle Tagesspalten gleich breit.",
      "Neu: „Alle erledigt“ oben im Block der Wochenwartung (COBAS Pro I/II „Wöchentlich (Mittwoch, TD)“, CS 1 Mittwoch, CS 2 Donnerstag) trägt alle noch offenen Aufgaben mit einem Klick ein. Jede Aufgabe lässt sich weiterhin einzeln abhaken; einzelne mit „Ändern“ zurücknehmen.",
      "Geändert: Logo im Kopf ist jetzt das Klinikum-Logo (www/klinikum-logo.png).",
      "Neu: „Ändern“ setzt eine versehentliche Wahl zurück, danach kann neu gewählt werden – in der Tagesliste und unter „Überfällige Aufgaben“. Wie bisher nur bei eigenen Einträgen (Admins: alle); die Bemerkung bleibt erhalten.",
      "Behoben: Ein Haken unter „Überfällige Aufgaben“ stand beim Fälligkeitstag, ohne dass zu sehen war, wann die Wartung wirklich gemacht wurde (Rückmeldung COBAS Pro I). Der Eintrag bleibt beim Fälligkeitstag, bekommt aber automatisch die Bemerkung „Nachgeholt am <Datum>“ (bei einem Grund: „Nachgetragen am <Datum>“), sichtbar in der Monatsübersicht und im PDF."
    )
  ),
  list(
    version = "1.9.1", date = "2026-11-10",
    title   = "CS 1/CS 2: Monatswartung am Tag der Wochenwartung; Fotometerlampe CS 1 unter „Bei Bedarf“",
    changes = c(
      "Geändert: CS 1 und CS 2 – die monatliche Wartung ist jetzt alle 4 Wochen am Tag der Wochenwartung fällig und erscheint dann zusammen mit ihr: CS 1 mittwochs (nächster Termin 25.11.2026), CS 2 donnerstags (nächster Termin 12.11.2026). Bisher lag sie auf einem Montag.",
      "Geändert: Farben der Abschnitte in den täglichen Aufgaben – ohne Ampelfarben: täglich schiefergrau, wöchentlich blau, 14-tägig indigo, monatlich helles Lila, quartalsweise braun, bei Bedarf hellgrau.",
      "Geändert: CS 1 – „Fotometerlampe kalibrieren/wechseln“ steht jetzt unter „Bei Bedarf“ statt „Monatlich“ und hat wie bei CS 2 ein Kalenderfeld für den letzten Wechsel; die App zeigt den nächsten Wechsel nach 35 Tagen und erinnert auf der Startseite. Bisherige Einträge und Bemerkungen bleiben bei der Aufgabe.",
      "Behoben: Beim Verschieben einer Aufgabe in einen anderen Abschnitt (Admin) wanderten die persönlichen „Als gelesen markiert“-Vermerke nicht mit."
    )
  ),
  list(
    version = "1.9.0", date = "2026-10-27",
    title   = "CS 2: Fotometerlampe mit Erinnerung; Passwörter selbst verwalten",
    changes = c(
      "Neu: CS 2 – bei „Fotometerlampe kalibrieren/wechseln“ wird das Datum des letzten Wechsels im Kalender eingetragen (wie bei den O neg-Konserven). Die App zeigt den nächsten Wechsel nach 35 Tagen (ca. 5 Wochen / 1000 Std.): blau = später, gelb = in 4 Tagen oder weniger, rot = überfällig.",
      "Neu: Die Startseite zeigt auf der Karte von CS 2 den nächsten Lampenwechsel. Jede Eingabe steht im Änderungsprotokoll („Lampenwechsel eingetragen“).",
      "Geändert: Passwörter brauchen nur noch mindestens 4 Zeichen (vorher 8).",
      "Neu: „Passwort ändern“ oben neben „Abmelden“ – mit dem aktuellen Passwort ein neues festlegen und optional eine Sicherheitsfrage hinterlegen.",
      "Geändert: „Passwort vergessen?“ – nach der richtigen Antwort auf die Sicherheitsfrage wird das neue Passwort direkt im selben Dialog festgelegt (vorher: mit leerem Passwortfeld erneut anmelden). Nach 5 falschen Antworten ist der Dialog gesperrt.",
      "Neu: Augen-Symbol in allen Passwortfeldern, auch in den Dialogen – ein Klick zeigt das eingegebene Passwort."
    )
  ),
  list(
    version = "1.8.2", date = "2026-10-26",
    title   = "Nachtrag: „Nicht erledigt“ wie in der Tagesliste",
    changes = c(
      "Behoben: Im Nachtrag fehlte die Schaltfläche „Nicht erledigt“; „NE“ war nur in der Grund-Auswahl versteckt. Der Nachtrag hat jetzt dieselben Bedienelemente wie die Tagesliste: „Erledigt“ oder „Nicht erledigt“, danach Grund und Bemerkung.",
      "Geändert: Bereits gespeicherte Einträge (z. B. „NE“ oder „WE“) werden im Nachtrag mit ihrem Grund angezeigt. Ist „Erledigt“ angekreuzt, gilt der Haken; eine offene NE-Meldung wird damit geschlossen und bleibt dokumentiert."
    )
  ),
  list(
    version = "1.8.1", date = "2026-10-26",
    title   = "Nachtrag: Kalender wieder sichtbar",
    changes = c(
      "Behoben: Beim Nachtrag öffnete sich der Kalender hinter dem Dialog und war kaum sichtbar. Er liegt jetzt über dem Dialog (auch bei „Info bearbeiten“)."
    )
  ),
  list(
    version = "1.8.0", date = "2026-10-23",
    title   = "Info / Wartung bei Bedarf; Fehlerbehebungen bei Terminen",
    changes = c(
      "Neu: „Info / Wartung bei Bedarf“ für alle Geräte – Freitext für Arbeiten außerhalb des Plans (z. B. Nadelreinigung, Messzellwechsel). Eingabe unter „Tägliche Aufgaben“, Anzeige in der Monatsübersicht und im PDF. Eigene Einträge lassen sich bearbeiten und löschen; jede Änderung steht im Änderungsprotokoll.",
      "Behoben: Wochenenden wurden bei deutscher Spracheinstellung nicht erkannt; Monats-, Quartals- und 4-Wochen-Termine konnten auf ein Wochenende fallen oder wurden nie fällig.",
      "Behoben: „14-tägig (Mittwoch)“ war am Jahreswechsel 2026/2027 doppelt fällig; jetzt strikt alle 14 Tage.",
      "Behoben: Die Erinnerung zum Elektroden-/Schlauchaustausch der COBAS Pro erschien nie.",
      "Behoben: Das Hilfe-Menü „?“ öffnete sich hinter der Navigationsleiste."
    )
  ),
  list(
    version = "1.7.1", date = "2026-10-19",
    title   = "Fehlerbehebung Bemerkungen; Bemerkungen im PDF",
    changes = c(
      "Behoben: Nach „Später“, „Zur Aufgabe“ oder „Als gelesen markieren“ im Hinweis „Nicht erledigte Aufgaben“ wurde die Bemerkung mit dem Kürzel der angemeldeten Person neu gespeichert und ein „NE“ konnte verloren gehen. Bemerkungen werden jetzt nur gespeichert, wenn sich Text oder Grund wirklich ändern; ein leerer Grund behält den gespeicherten.",
      "Neu: Das PDF der Monatsübersicht enthält die Bemerkungen – ein * in jeder Zelle mit Bemerkung und die Liste „Bemerkungen“ (Datum, Aufgabe, Eintrag, Bemerkung, Von) am Ende."
    )
  ),
  list(
    version = "1.7.0", date = "2026-10-19",
    title   = "Neue Navigation, vorzeitig erledigen, Fälligkeiten und Hilfe-Menü",
    changes = c(
      "Neu: Navigationsleiste oben statt Seitenleiste; Startseite im Stil des LabTools-Portals mit Arbeitsplatz-Karten in den Deckelfarben.",
      "Neu: Hilfe-Menü „?“ (auch auf der Anmeldeseite) mit Dokumentation (PDF), GitHub, Datenschutz und Impressum; Impressum und Datenschutz in der Fußzeile.",
      "Neu: Ablauf je Aufgabe – erst „Erledigt“ oder „Nicht erledigt“, dann Kommentar bzw. Grund und Bemerkung.",
      "Neu: Tab „Überfällige Aufgaben (offen: N)“ für alle versäumten Einträge der letzten 14 Tage.",
      "Neu: Vorzeitig erledigen – Bereich „Demnächst fällig“; ein Haken bis 7 Tage vor dem Termin zählt für den Termin.",
      "Neu: Monatsübersicht mit Wochentagen, Fälligkeiten (gelb = fällig, grün = erledigt), ✎ für Bemerkungen und Liste „Bemerkungen in diesem Monat“.",
      "Neu: Startseite erinnert 4 Tage vorher an monatliche/quartalsweise Wartungen und an die Rücksendung von O neg-Konserven.",
      "Neu: Probenannahmeplatz – Kalenderfeld für das Verfallsdatum der nächsten O neg-Konserve; Druckerstatus je Tag- und Nachtdienst.",
      "Neu: Nachtrag auch für nicht fällige Aufgaben; Admins können für Kolleginnen und Kollegen eintragen.",
      "Geändert: „Am ersten Dienstag/Freitag im Monat“ = echter erster Dienstag/Freitag; Optilite monatlich am ersten Freitag.",
      "Behoben: Flackern und Verlangsamung beim schnellen Abhaken; Einträge im Änderungsprotokoll gingen teilweise verloren; Grund-Code beim Nachtrag mit Bemerkung.",
      "Schneller: gemeinsame Datenbankverbindung, schnellere Monatsübersicht und Geräte-Übersicht."
    )
  ),
  list(
    version = "1.6.1", date = "2026-10-01",
    title   = "Rubriken in der Monats\u00fcbersicht wieder sichtbar",
    changes = c(
      "Behoben: In der Monats\u00fcbersicht wurden die Rubrikzeilen (\u201eT\u00e4glich\u201c, \u201eW\u00f6chentlich (Mittwoch)\u201c, \u201eQuartalsweise\u201c \u2026) seit dem Fixieren der Aufgabenspalte wei\u00df dargestellt. Ursache war eine CSS-Regel, die die Farbe der fixierten Spalte \u00fcberschrieben hat.",
      "Behoben: Rubriken ohne hinterlegten Zeitplannamen (z. B. \u201eArbeitst\u00e4glich\u201c, \u201ePFA (SN 00398)\u201c, \u201eO neg-Konserven \u2026\u201c) wurden gar nicht als Rubrik erkannt. Die Erkennung l\u00e4uft jetzt \u00fcber die Zeilenstruktur statt \u00fcber den Text, damit jede Rubrik erfasst ist.",
      "Ge\u00e4ndert: Alle Rubrikzeilen erscheinen einheitlich in der Hausfarbe Blau statt in unterschiedlichen Kategoriefarben."
    )
  ),
  list(
    version = "1.6.0", date = "2026-09-30",
    title   = "R\u00fcckmeldungen aus dem Labor umgesetzt",
    changes = c(
      "Neu: Schaltfl\u00e4che \u201eNachtrag\u201c in der Monats\u00fcbersicht -- Eintr\u00e4ge f\u00fcr einen beliebigen Tag der letzten 120 Tage k\u00f6nnen nachgetragen werden. Jeder Nachtrag wird im \u00c4nderungsprotokoll festgehalten.",
      "Ge\u00e4ndert: In der Monats\u00fcbersicht bleiben die Spalte \u201eAufgabe\u201c und die Tages-Kopfzeile beim Scrollen stehen.",
      "Ge\u00e4ndert: Probenannahmeplatz -- \u201eZentrifugen: Temperatursensor s\u00e4ubern\u201c und \u201eBestellung Magazin (Probenannahme)\u201c sind jetzt zwei getrennte Aufgaben.",
      "Ge\u00e4ndert: Euroimmun Analyzer I -- w\u00f6chentliche Wartung jetzt dienstags (monatlich war bereits dienstags).",
      "Ge\u00e4ndert: Hydrasys -- w\u00f6chentliche und monatliche Wartung jetzt mittwochs.",
      "Ge\u00e4ndert: Phadia 250 -- w\u00f6chentliche Wartung jetzt freitags (monatlich war bereits freitags)."
    )
  ),
  list(
    version = "1.5.0", date = "2026-09-29",
    title   = "PDF-Export ohne LaTeX",
    changes = c(
      "Behoben: PDF-Export funktioniert wieder -- er ben\u00f6tigt kein LaTeX (xelatex) und keine .Rmd-Vorlage mehr.",
      "Ge\u00e4ndert: Das PDF zeigt jetzt eine Monats\u00fcbersicht -- alle Tage des Monats nebeneinander auf einer Seite (vorher eine Seite je Kalenderwoche).",
      "Ge\u00e4ndert: In erledigten Tagesfeldern steht das Namensk\u00fcrzel der Person statt eines Hakens -- im gef\u00fcllten wie im leeren Plan.",
      "Behoben: Aufgaben, die nicht auf eine Seite passen, werden auf Folgeseiten fortgesetzt statt weggelassen.",
      "Neu: Monat und Jahr sind beim leeren Wartungsplan-PDF w\u00e4hlbar.",
      "Behoben: CSV-Export wurde mit der Endung .pdf angeboten.",
      "Ge\u00e4ndert: Pakete rmarkdown, knitr, kableExtra und pdftools werden nicht mehr ben\u00f6tigt."
    )
  ),
  list(
    version = "1.4.0", date = "2026-09-22",
    title   = "Audit-Trail, neues Dashboard, Login-Redesign",
    changes = c(
      "Neu: \u00c4nderungsprotokoll (Audit-Trail) mit Filtern und CSV-Export.",
      "Neu: Dashboard mit Kachel \u201e\u00dcberf\u00e4llig von gestern\u201c und Tagesfortschritt.",
      "Neu: \u201eAls gelesen markieren\u201c f\u00fcr Hinweise -- wirkt nur f\u00fcr die jeweilige Person.",
      "Ge\u00e4ndert: Anmeldeseite in einer einheitlichen Akzentfarbe.",
      "Entfernt: Kachel \u201eGer\u00e4te erledigt\u201c (z\u00e4hlte Ger\u00e4te statt Aufgaben).",
      "Entfernt: Men\u00fcpunkt \u201eCheckliste\u201c -- Zugang \u00fcber die Ger\u00e4tekarten."
    )
  ),
  list(
    version = "1.3.0", date = "2026-09-15",
    title   = "COBAS Pro: Mittwochs-Zeitpl\u00e4ne, Hinweis nennt die Aufgabe",
    changes = c(
      "Neu: COBAS Pro I/II mit \u201e14-t\u00e4gig (Mittwoch)\u201c und \u201eMonatlich (Mittwoch, alle 4 Wochen)\u201c.",
      "Behoben: Hinweis zeigte \u201eAufgabe 18\u201c ohne Namen -- jetzt mit Ger\u00e4t, Datum und Abschnitt."
    )
  ),
  list(
    version = "1.2.0", date = "2026-09-08",
    title   = "Nur \u201eNicht erledigt\u201c erzeugt noch Hinweise",
    changes = c(
      "Ge\u00e4ndert: Dokumentationscodes (WE, FT, \u00d8, W.e., ne, D, sQ) l\u00f6sen keinen Hinweis mehr aus.",
      "Neu: Offene \u201eNE\u201c-Meldungen werden rot hervorgehoben.",
      "Neu: Ein sp\u00e4terer abweichender Eintrag schlie\u00dft die offene NE-Meldung automatisch.",
      "Ge\u00e4ndert: \u201eErledigt\u201c l\u00f6scht die Bemerkung nicht mehr, sondern schlie\u00dft sie."
    )
  )
)

# The Änderungsprotokoll uses DT for sorting/filtering when it is available.
# It is an optional dependency: if the package is missing the viewer falls
# back to a plain table instead of preventing the whole app from starting.
HAS_DT <- requireNamespace("DT", quietly = TRUE)
