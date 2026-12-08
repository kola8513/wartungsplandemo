# Changelog

Alle nennenswerten Änderungen am **Wartungsplan Zentrallabor** werden in dieser
Datei dokumentiert.

Das Format orientiert sich an [Keep a Changelog](https://keepachangelog.com/de/1.1.0/),
die Versionierung an [Semantic Versioning](https://semver.org/lang/de/):

- **MAJOR** – Änderungen, die bestehende Abläufe brechen (z. B. Datenmigration nötig)
- **MINOR** – neue Funktionen, abwärtskompatibel
- **PATCH** – Fehlerbehebungen

> **Hinweis:** Dies ist das *technische* Änderungsprotokoll der Anwendung.
> Das *fachliche* Protokoll – wer wann welchen Wartungseintrag geändert hat –
> steht in der Anwendung unter **Änderungsprotokoll** (Tabelle `app_audit_log`).

---

## [Unveröffentlicht]

## [1.13.0] – 2026-12-08

Bilder werden in der App hochgeladen statt von Hand in den Ordner `www/` gelegt.

### Neu
- **Logo hochladen** (Seite „Kopf-/Fußzeile“, Box „Übersicht Header“): PNG oder
  JPEG, höchstens 1 MB, mit Vorschau; „Standard-Logo wiederherstellen“ entfernt
  das eigene Logo wieder. Das Feld „Pfad zum Logo (relativ zu www/)“ und die
  Hinweise auf `www/uploads/` entfallen.
- **Gerätebild hochladen / entfernen** – auf der Seite „Kopf-/Fußzeile“ (für
  das gewählte Gerät) und beim Gerät unter „Geräte-Informationen & Bild“.
  Nur Admins.
- Gespeichert als Base64-Text in der Datenbank (`app_images.img_data`,
  `device_layout.image_data` / `image_mime`, per `ALTER TABLE … ADD COLUMN IF
  NOT EXISTS` in `ensure_schema()`). Dateityp wird an den ersten Bytes geprüft,
  nicht an der Endung (`image_mime_of()`, `read_upload_image()`). Änderungen
  stehen im Änderungsprotokoll (`bild.logo`, `bild.geraet`).
- Für die Demo: `IMAGE_SESSION_ONLY <- TRUE` zeigt hochgeladene Bilder nur in
  der eigenen Browser-Sitzung und speichert nichts.

### Behoben
- „Logo-Pfad speichern“ brach mit *Parameter 3 does not have length 1* ab:
  `save_app_image()` übergab `NULL` statt `NA` an die Datenbank.

### Hinweis
- Bereits gesetzte Pfade (`app_images.img_path`, `device_layout.footer_path`)
  werden weiter angezeigt, bis ein Bild hochgeladen oder entfernt wird.

## [1.12.0] – 2026-12-07

Vorbereitung der Veröffentlichung auf GitHub: keine internen Angaben mehr im Code.

### Geändert
- **Lab-spezifische Angaben in die `.Renviron`.** Bisher standen im Code die
  Vornamen der Ansprechpersonen (Anmeldeseite, Hinweis „Keine Sicherheitsfrage
  hinterlegt“, Hinweis zu Seriennummern), die Kürzel der beim Start angelegten
  Admins (`ensure_schema()`) und ein Benutzer mit Zugriff auf
  „Kopf-/Fußzeile“. Jetzt aus der `.Renviron` des App-Ordners:
  - `WP_ADMIN_CONTACT="…"` – Ansprechpersonen; ohne Eintrag „Ihre
    Administratorin oder Ihren Administrator“ (`admin_contact_text()`)
  - `WP_SEED_ADMINS=…` – Kürzel, kommagetrennt; ohne Eintrag werden keine
    Admins angelegt (`seed_admin_initials()`)
  - `WP_LAYOUT_EDITORS=…` – Nicht-Admins, die die Seite „Kopf-/Fußzeile“
    öffnen dürfen (`can_open_layout()`); Speichern bleibt Admins vorbehalten
    (wie bisher).
  Mit den bisherigen Werten in der `.Renviron` verhält sich die App wie 1.11.2.
- **Vorlage Sysmex XQ-320:** „(Tel. siehe Aushang)“ statt interner
  Telefonnummern. Betrifft nur neu angelegte Pläne (Demo, neue Installationen);
  gespeicherte Pläne in `device_tables` behalten ihre Texte.
- **Hilfe-Menü „?“ → GitHub** zeigt auf `github.com/kola8513/wartungsplandemo`
  (das alte Repository ist archiviert).

### Hinzugefügt
- Tests `test-v1-12-0.R` für die drei Einstellungen und dafür, dass der Code
  keine Telefonnummern, Vornamen oder Kürzel des Labors mehr enthält.

## [1.11.2] – 2026-11-26

### Behoben
- **Nachtrag überschrieb die Kürzel von Kolleginnen** (Rückmeldung Hämatologie
  g7, 24.11.2026: Aufgaben einer Kollegin standen mit dem Kürzel einer anderen Person da). Der
  Nachtrag-Dialog zeigt schon erledigte Aufgaben angehakt; beim Speichern wurde
  jede angehakte Aufgabe neu als „✓ (<wer speichert>)“ geschrieben. Jetzt
  behalten erledigte Aufgaben ihr Kürzel (`nachtrag_cell_value()`); der
  Nachtrag schreibt nur neue Einträge. Betroffene Zellen aus früheren
  Nachträgen lassen sich über `app_audit_log` (Aktion `nachtrag.eintrag`,
  `old_value`) wiederherstellen.

## [1.11.1] – 2026-11-24

### Behoben
- **COBAS Pro I/II: „Zuletzt getauscht am“ wurde verschoben** (Rückmeldung
  Pro II, Elektrodentausch So 22.11.2026): das eingegebene Datum wurde auf den
  nächsten Mittwoch „gerundet“ (`snap_to_working_wednesday()`) und als 25.11.
  gespeichert – in der Zukunft, und jeder Korrekturversuch wurde wieder
  verschoben. Jetzt wird der eingegebene Tag gespeichert, Daten in der Zukunft
  abgewiesen (`max = Sys.Date()`). Der nächste Termin bleibt der erste
  Mittwoch des Zielmonats (`replacement_next_due()`), ändert sich also nicht.
- **PDF Monatsübersicht: Aufgaben vollständig.** Lange Aufgabentexte wurden
  nach 56 Zeichen mit „…“ abgeschnitten (z. B. „MVZ Del QC Validation (Tel: …)
  – Low + high…“). Jetzt wortweise auf bis zu 3 Zeilen umbrochen (gemessen mit
  cairo, `wrap_pdf_task_lines()`); die Zeilenhöhe passt sich an, der
  Seitenumbruch rechnet nach Höhe statt nach Zeilenzahl.
- Nach „Seriennummern speichern“ und „Draft laden“ wurde die Monatsübersicht
  ohne Fälligkeitsfarben neu gezeichnet; jetzt zeichnet der zentrale
  Beobachter neu (`rv$remarks_rev`).

### Geändert
- **Farben der Monatsübersicht deutlicher:** `SCHEDULE_FAMILY_TINT` kräftiger
  (wöchentlich #bbdefb, 14-tägig #c5cae9, monatlich #e6c3ef, quartalsweise
  #d7ccc8), erledigt #c8e6c9, Wochenende #eeeeee. Fällige Tage zusätzlich mit
  Balken unten in der Rubrikfarbe. Die Legende wird aus denselben Konstanten
  gebaut (`due_legend_ui()`), vorher feste CSS-Farben, die kaum sichtbar waren.

## [1.11.0] – 2026-11-23

### Neu
- **Ambulanz-Kontrollen am Wochenende automatisch „WE“** (Rückmeldung
  Hämatologie, 15.11.2026): die sechs QC-Validierungen von MVZ Del, Tag.Kli.
  Onko und Kikra Ambulanz am Sysmex XQ-320 (g15) werden für Samstag und
  Sonntag mit „WE“ eingetragen – nur leere Zellen, nie im Voraus, von „auto“,
  mit Eintrag im Änderungsprotokoll. Läuft beim Öffnen des Geräts und auf der
  Startseite (einmal pro Tag). Helfer `auto_weekend_fill()`,
  Liste `AUTO_WEEKEND_TASKS`.

### Geändert
- **CS 1 / CS 2: eine Montagsbestellung** – „Bestellung Verbrauchsmaterial“
  bleibt bei CS 1. „Montags Bestellung“ (CS 1) und „Bestellung
  Verbrauchsmaterial“ (CS 2) werden beim ersten Öffnen einmalig entfernt,
  samt ihrer Haken/Bemerkungen; leere Rubriken fallen mit weg, die übrigen
  Einträge rücken mit (`plan_task_removal()`, `migrate_cs_order()`).
  Vorlagen angepasst.
- **Kalender neben den täglichen Aufgaben**: Hover-Hinweis je Tag listet die
  fälligen Aufgaben mit Gerät (z. B. „PFA: Trigger-Lösung erneuern“),
  „Nächste Termine“ nennt die Geräte (`task_row_context()`).

### Entfernt
- Fenster „Offene Wartungsaufgaben heute“ nach der Anmeldung (nur noch über
  die Kacheln der Startseite).

## [1.10.0] – 2026-11-23

### Neu
- **Seitenleiste neben den täglichen Aufgaben** (Rückmeldung: die Liste
  wirkte leer): Fortschritt von heute („3 von 14 erledigt“), Monatskalender
  mit den Wartungsterminen des Geräts (wöchentlich blau, monatlich lila,
  14-tägig indigo, quartalsweise braun; Streifen = mehrere Wartungen am
  selben Tag; heute umrandet; blättern ‹ ›) und die nächsten 5 Termine.
  Auf schmalen Bildschirmen steht sie unter der Liste.
  Helfer `schedule_family()`, `schedule_due_by_day()`, `calendar_cell_style()`.
- **„Ändern“** bei jeder heutigen Aufgabe und unter „Überfällige Aufgaben“
  (dort für den Fälligkeitstag, Vermerk „Nachgeholt am …“ wird mit entfernt):
  setzt eine versehentliche Wahl
  zurück (Eintrag löschen, Grund wie NE entfernen, Bemerkung bleibt). Gleiche
  Regel wie beim Entfernen des Hakens: nur eigene Einträge, Admins alle;
  sonst ein Hinweis. Löschung steht wie bisher im Änderungsprotokoll.
- **„Alle erledigt“ für die Wochenwartung**: COBAS Pro I und II im Block
  „Wöchentlich (Mittwoch, TD)“ (Rückmeldung: die 14 Aufgaben werden
  zusammen gemacht), CS 1 „Wöchentlich (Mittwoch)“ und CS 2 „Wöchentlich
  (Donnerstag)“. Die Aufgaben bleiben zusätzlich einzeln abhakbar. Ein Klick (mit Rückfrage) trägt jede Aufgabe des Blocks
  mit eigenem Haken von heute ein; Aufgaben mit schon vorhandenem Eintrag
  bleiben, wie sie sind. Einzelne lassen sich mit „Ändern“ zurücknehmen.
  Nur an dem Tag, an dem der Block fällig ist. Helfer `bulk_done_allowed()`,
  `section_task_rows()`, Liste `BULK_DONE_SECTIONS`.

### Geändert
- **Logo im Kopf: Klinikum-Logo** (`www/klinikum-logo.png`). Leerer Pfad
  oder alter Standard `hub-header.png` wird beim Start umgestellt; fehlt die
  Bilddatei im App-Ordner, wird das Klinikum-Logo genommen
  (`hub_logo_src()`).
- **Farben nach Wartungsart, überall gleich** (Vorschlag B): wöchentlich
  blau, 14-tägig indigo, monatlich lila, quartalsweise braun – im Kalender,
  in den Abschnitten der Tagesliste und in der Monatsübersicht (Rubrikzeilen
  dunkel, fällige Tage hell in derselben Farbe, Legende über der Tabelle).
  Ampelfarben bleiben frei: Grün nur für erledigt, Rot für nicht erledigt;
  Gelb wird nicht mehr für „fällig“ benutzt. Wochenende jetzt hellgrau.
  Konstanten `SCHEDULE_FAMILY_DARK`, `SCHEDULE_FAMILY_TINT`,
  Helfer `schedule_header_color()`.
- **Tägliche Aufgaben kompakter** (Rückmeldung Test): Liste höchstens 820 px
  breit, Kalender direkt rechts daneben (unter 900 px darunter), Aufgabe und
  Knöpfe in einer Zeile.
- **Monatsübersicht nur Anzeige**: Eingaben oder Einfügen in der Tabelle
  wurden nie gespeichert und verschwanden nach dem Abmelden; die Tabelle ist
  jetzt schreibgeschützt (kein Kontextmenü). Tagesspalten gleich breit,
  Spalte Aufgabe 340 px, eine Zeile pro Aufgabe (voller Text im
  Hover-Hinweis) – vorher verschob ein umbrochener Aufgabentext die Zeilen
  gegenüber den Tagesspalten.
- Rubrikfarben der Monatsübersicht = Abschnittsfarben der Tagesliste
  (auch Täglich schiefergrau, Bei Bedarf hellgrau).

### Behoben (Test 1.10.0)
- Karte „Tagesfortschritt“ auf der Startseite war zusammengedrückt (Klasse
  `wp-progress` doppelt benutzt; Seitenleiste nutzt jetzt `side-progress`).
- **Erledigt / Nicht erledigt als Knöpfe** (Vorschlag A): beide bleiben
  sichtbar, die Wahl wird markiert (erledigt grün mit Kürzel, nicht erledigt
  rot), der andere Knopf wird grau gestrichelt und schaltet mit einem Klick um.
  Nur Darstellung – die Speicherlogik ist unverändert.

### Behoben
- **Nachträge unter „Überfällige Aufgaben“** (Rückmeldung COBAS Pro I,
  11.11.2026: Messzellreinigung und ISE-Schlauchsystem am 11.11. gemacht,
  Haken stand am 04.11.). Der Eintrag bleibt beim Fälligkeitstag (Termin gilt
  als erledigt, Folgetermine unverändert), die Bemerkung bekommt automatisch
  „Nachgeholt am TT.MM.JJJJ“ (bei einem Grund: „Nachgetragen am …“); eigener
  Text folgt nach „–“. Haken zurücknehmen entfernt den Vermerk wieder.
  Hinweis dazu über der Liste. Helfer `late_entry_note()`, `strip_late_note()`.

## [1.9.1] – 2026-11-10

### Geändert
- **CS 1 / CS 2: monatliche Wartung am Tag der Wochenwartung**
  (Rückmeldung Gerinnungsplatz): alle 4 Wochen, CS 1 mittwochs (nächster
  Termin 25.11.2026), CS 2 donnerstags (12.11.2026). Neue Rubriken
  „Monatlich (Mittwoch, mit Wochenwartung)“ / „Monatlich (Donnerstag, mit
  Wochenwartung)“ (`CS1_MONTHLY_ANCHOR`, `CS2_MONTHLY_ANCHOR`); gespeicherte
  Pläne werden beim Laden umbenannt (nur Kopfzeile, Haken bleiben).
  Bisher: „Monatlich“ = 28-Tage-Zyklus ab einem Montag.
- **Farben der Abschnitte ohne Ampelfarben** (Rot/Gelb/Grün bedeuten im Labor
  erledigt/offen/überfällig): täglich schiefergrau, wöchentlich blau, 14-tägig
  indigo, alle monatlichen Rubriken helles Lila, quartalsweise braun,
  bei Bedarf hellgrau. Vorher u. a. täglich grün, Wochentage orange-rot.
- **CS 1: Fotometerlampe unter „Bei Bedarf“ mit Kalenderfeld** (wie CS 2):
  Die Lampe wird nach Betriebsstunden gewechselt (alle 1000 Std. / ca.
  5 Wochen), nicht monatlich. Die Aufgabe wird beim ersten Laden einmalig aus
  „Monatlich“ ans Ende von „Bei Bedarf“ verschoben (`migrate_cs1_lamp()`);
  Haken, Bemerkungen und Vermerke wandern mit. Protokolliert als
  „Plan angepasst (System)“. `LAMP_DEVICES` = CS 1 und CS 2.

### Technisch
- **Test-App mit eigenen Variablennamen:** die Test-App (`/srv/shiny-server/wartungsplan-test/`,
  gleiche `app.R`) liest `Test_DB_NAME`, `Test_DB_USER`, `Test_DB_PASSWORD`, `Test_DB_HOST`,
  `Test_DB_PORT`; die Produktion weiter `DB_*`. Die App bricht ab, wenn beide gesetzt sind,
  `Test_DB_NAME` nicht auf `_test` endet oder `DB_NAME` auf eine Test-/Demo-Datenbank zeigt.
  Anmeldeseite und Menü zeigen dann „TESTUMGEBUNG“. Testdatenbank umbenannt:
  `postgresdb_test` → `wartungsplan_test`, eigener Benutzer `wartungsplan_test`.

### Behoben
- Beim Verschieben einer Aufgabe in einen anderen Abschnitt (Admin
  „Aufgabe bearbeiten“) wurde `device_task_remark_ack` („Als gelesen
  markiert“) nicht mitverschoben. Die Verschiebe-Funktionen liegen jetzt auf
  oberster Ebene und werden von Admin-Werkzeug und Migration gemeinsam genutzt.

## [1.9.0] – 2026-10-27

### Hinzugefügt
- **CS 2: Fotometerlampe mit Kalenderfeld und Erinnerung** (Vorschlag aus dem
  Labor, gelöst wie bei den O neg-Konserven): Bei „Fotometerlampe
  kalibrieren/wechseln“ wird das Datum des letzten Wechsels eingetragen. Die
  App zeigt den nächsten Wechsel nach 35 Tagen (ca. 5 Wochen / 1000 Std.) als
  farbiges Etikett (blau = später, gelb = ≤ 4 Tage, rot = überfällig) und auf
  der Gerätekarte der Startseite. Gespeichert in
  `device_task_meta.last_replaced_date`, protokolliert als
  „Lampenwechsel eingetragen“. Weitere Geräte: ID in `LAMP_DEVICES` ergänzen.
- **„Passwort ändern“** oben neben „Abmelden“: aktuelles Passwort, neues
  Passwort zweimal; optional eine (neue) Sicherheitsfrage. Personen ohne
  Sicherheitsfrage werden darauf hingewiesen.

### Geändert
- **Passwörter: mindestens 4 statt 8 Zeichen** (Rückmeldung aus dem Labor).
  Einstellbar über `PASSWORD_MIN_CHARS`; gilt für Erstanmeldung,
  „Passwort vergessen?“ und „Passwort ändern“.
- **„Passwort vergessen?“ in einem Schritt:** nach der richtigen Antwort auf die
  Sicherheitsfrage wird das neue Passwort direkt im Dialog gespeichert (vorher:
  Passwort wurde gelöscht und man musste sich mit leerem Feld neu anmelden).
  Nach 5 falschen Antworten je Sitzung ist der Dialog gesperrt. Protokolliert
  als „Passwort zurückgesetzt (Sicherheitsfrage)“ bzw. „Passwort-Reset: falsche
  Antwort“; „Passwort geändert“ für die Änderung nach Anmeldung.
- **Augen-Symbol in allen Passwortfeldern**, jetzt auch in den Dialogen
  „Passwort ändern“ und „Passwort vergessen?“: ein Klick zeigt das eingegebene
  Passwort, ein zweiter verbirgt es wieder.

## [1.8.2] – 2026-10-26

### Behoben
- **Nachtrag: „Nicht erledigt“ fehlte.** Der Nachtrag hatte nur „Erledigt“ und
  eine Grund-Auswahl, deren abgeschnittene Beschriftung („Bitte auswählen,
  warum die Aufg…“) nicht zeigte, dass dort „NE – Nicht erledigt“ steht. Er hat
  jetzt dieselben Bedienelemente wie die Tagesliste: „Erledigt“ oder
  „Nicht erledigt“ → Grund → Bemerkung (bei NE hervorgehoben).

### Geändert
- Gespeicherte Codes (NE, WE, …) erscheinen im Nachtrag vorausgewählt.
- Ist „Erledigt“ angekreuzt, wird der Haken gespeichert, auch wenn vorher ein
  Grund gewählt war (die Auswahl ist dann ausgeblendet). Eine offene
  NE-Meldung wird dadurch geschlossen; der Code „NE“ bleibt an der Bemerkung
  dokumentiert (`keep_option = TRUE`).

## [1.8.1] – 2026-10-26

### Behoben
- **Nachtrag: Kalender öffnete sich hinter dem Dialog.** Beim Klick auf
  „Datum“ lag der Kalender unter dem grauen Hintergrund des Dialogs und war
  kaum sichtbar. Der Kalender liegt jetzt über Dialogen (betrifft auch
  „Info bearbeiten“).

## [1.8.0] – 2026-10-23

### Hinzugefügt
- **Info / Wartung bei Bedarf** für alle Geräte (Vorschlag aus dem Labor,
  COBAS Pro, 23.10.2026): Freitext für Arbeiten außerhalb des Plans, z. B.
  Nadelreinigung oder Messzellwechsel. Eingabe unter „Tägliche Aufgaben“
  (Datum bis 120 Tage zurück), Anzeige dort (letzte 30 Tage), in der
  Monatsübersicht und im PDF (Liste „Bemerkungen / Info“). Eigene Einträge
  lassen sich bearbeiten und löschen, Administratoren können alle bearbeiten
  und löschen. Löschen ist ein Soft-Delete; Anlegen, Ändern (vorher/nachher)
  und Löschen stehen im Änderungsprotokoll. Neue Tabelle
  `device_info_note` (wird beim Start automatisch angelegt).

### Behoben
- Das Hilfe-Menü „?“ öffnete sich hinter der Navigationsleiste.

Gefunden durch die automatischen Tests (Prüfbericht vom 22.10.2026):

- **Wochenende wurde bei deutscher Spracheinstellung nicht erkannt**
  (`first_workday_of_month`, 28-Tage-Zyklen, `is_biweekly_monday`): Monats- und
  Quartalstermine konnten auf ein Wochenende fallen; „14-tägig“ (montags) war
  nie fällig. Wochentage jetzt sprachunabhängig über `format(d, "%u")`.
- **Quartalsweise und „alle 4 Wochen“ wurden in Datumsreihen nie fällig**
  (Vergleich mit `identical()`, seit R 4.5 sind Datumsreihen ganzzahlig).
  Vergleich jetzt mit `==`.
- **„14-tägig (Mittwoch)“ am Jahreswechsel doppelt** (30.12.2026 und
  06.01.2027, Jahr mit 53 Kalenderwochen). Jetzt strikt alle 14 Tage ab
  09.09.2026; alle Termine 2026 bleiben gleich.
- **Erinnerung zum Elektroden-/Schlauchaustausch der COBAS Pro erschien nie**:
  „alle 2 Monate“ wurde nicht gelesen (`extract_replacement_months`).
- Unbekannte Kürzel (z. B. „Tech“) brachen die Anzeige ab (`option_full_label`).
- Einträge im Änderungsprotokoll gingen bei kaltem Cache verloren (`log_event`).
- PDF-/CSV-Dateiname mit Gerätename und Monat statt Kürzel und `000000`
  (z. B. `Wartungsplan_Haematologie_2026-10.pdf`).
- Menü zeigte „Checkliste – g7“ statt des Gerätenamens; Uhrzeiten im roten
  Hinweis „Jetzt fällige Aufgaben“ erschienen doppelt.

## [1.7.1] – 2026-10-19

Fehlerbehebung zu 1.7.0.

### Behoben
- **Bemerkungen bekamen einen falschen Autor.** Nach „Später“, „Zur Aufgabe“ oder
  „Als gelesen markieren“ im Hinweis „Nicht erledigte Aufgaben“ wurde das
  Bemerkungsfeld mit dem vorhandenen Text gefüllt; die automatische Speicherung
  schrieb die Bemerkung daraufhin neu – mit dem Kürzel der angemeldeten Person
  und leerem Grund (ein „NE“ konnte verloren gehen). `upsert_remark()` speichert
  jetzt nur, wenn sich Text oder Grund wirklich ändern; das Auto-Speichern
  behält einen gespeicherten Grund (`keep_option = TRUE`).
  Bereits betroffene Bemerkungen lassen sich über das Änderungsprotokoll
  (letzte echte Änderung je Bemerkung) ermitteln und korrigieren.

### Hinzugefügt
- **Bemerkungen im PDF der Monatsübersicht:** ein blaues * in jeder Zelle mit
  Bemerkung und die Liste „Bemerkungen“ (Datum, Aufgabe, Eintrag, Bemerkung,
  Von) auf eigenen Seiten am Ende; Seitenzahlen zählen diese Seiten mit.

## [1.7.0] – 2026-10-19

Umsetzung der Rückmeldungen aus dem Labor (Oktober 2026).

### Hinzugefügt
- **Navigationsleiste oben** statt Seitenleiste (Geräte-Übersicht, Checkliste,
  Feedback, Menü „Verwaltung“ für Admins), bleibt beim Scrollen sichtbar.
- **Hilfe-Menü „?“** oben rechts, auch auf der Anmeldeseite: Dokumentation
  (`www/wartungsplan-handbuch.pdf`), GitHub, Datenschutz, Impressum. Impressum und
  Datenschutz zusätzlich in der Fußzeile. Links zentral in `WP_DOC_PDF`,
  `WP_GITHUB`, `WP_PRIVACY`, `WP_IMPRINT`.
- **Startseite** im Stil des LabTools-Portals; Arbeitsplatz-Karten in den
  Deckelfarben; Vorankündigung 4 Tage vor monatlichen/quartalsweisen Wartungen.
- **Tab „Überfällige Aufgaben (offen: N)“** für alle versäumten Einträge der
  letzten 14 Tage (auch tägliche Aufgaben).
- **Vorzeitig erledigen:** Bereich „Demnächst fällig“; ein Haken bis 7 Tage vor
  dem Termin zählt für den Termin (Tagesliste, überfällige Aufgaben, Startseite,
  Monatsübersicht).
- **Monatsübersicht:** Wochentage unter dem Datum, Fälligkeiten gelb/grün,
  ✎ für Bemerkungen, Liste „Bemerkungen in diesem Monat“, Legende.
- **Probenannahmeplatz:** Verfallsdatum der nächsten O neg-Konserve mit
  Rücksendetermin an das DRK (Spalte `device_task_meta.expiry_date`);
  Druckerstatus als zwei tägliche Aufgaben (Tagdienst / Nachtdienst).
- **Nachtrag:** auch nicht fällige Aufgaben; Admins können für Kolleginnen und
  Kollegen eintragen (Änderungsprotokoll nennt den Admin).

### Geändert
- **Ablauf je Aufgabe:** erst „Erledigt“ oder „Nicht erledigt“, dann Kommentar
  bzw. Grund (Pflicht) und Bemerkung. „Nicht erledigt“ speichert erst mit Grund.
- **„Am ersten Dienstag/Freitag im Monat“** ist der echte erste Dienstag/Freitag
  des Kalendermonats (vorher 4-Wochen-Rhythmus). Optilite: monatliche Wartung am
  ersten Freitag.
- Schriftgrößen der Kopf- und Navigationsleiste in px (Basisschrift 10px).

### Behoben
- Flackern und Verlangsamung beim schnellen Abhaken (Liste wird nicht mehr bei
  jedem Haken neu aufgebaut).
- Verlorene Einträge im Änderungsprotokoll (`log_event` mit gemeinsamer
  Verbindung).
- Grund-Code beim Nachtrag mit Bemerkung wurde als Steuerzeichen gespeichert.
- Kommentare in der Monatsübersicht lagen eine Zeile zu hoch.

### Performance
- Eine gemeinsame, geprüfte Datenbankverbindung (`DB_SHARED_CONNECTION=0`
  schaltet zurück); Monatsübersicht ca. 1,2 s → 0,18 s; Geräte-Übersicht mit
  einer Abfrage für alle Geräte; Gerätevorlagen werden zwischengespeichert.

## [1.6.1] – 2026-10-01

Nachbesserung zu 1.6.0: Darstellung der Rubriken in der Monatsübersicht.

### Behoben
- **Rubrikzeilen erschienen weiß.** Mit dem Fixieren der Aufgabenspalte in 1.6.0
  kam eine CSS-Regel hinzu, die allen Zellen der fixierten Spalte einen hellen
  Hintergrund mit `!important` gab. Handsontable spiegelt die fixierte Spalte in
  einen Klon (`.ht_clone_left`), dadurch hat diese Regel die Farbe überschrieben,
  die der Zell-Renderer inline setzt. Die Hintergrundregel wurde entfernt; die
  optische Trennlinie der fixierten Spalte bleibt erhalten.
- **Rubriken ohne bekannten Zeitplannamen wurden nicht als Rubrik erkannt.**
  Die Einfärbung verglich den Zellinhalt mit einer fest hinterlegten Liste von
  Zeitplannamen. Rubriken, die dort fehlten – z. B. „Arbeitstäglich“,
  „PFA (SN 00398)“, „Multiplate (SN 310071)“, „MC1“, „Nach jeder Migration“,
  „Elektrodenaustausch (Wartungspunkt 39)“, „Cobas u411 (SN 5637) /Schnellteste“,
  „O neg-Konserven werden 14 Tage vor dem Verfall …“ – blieben unformatiert.
  Die Erkennung erfolgt jetzt über die Zeilenstruktur der Gerätetabelle
  (Spalte `Header`), nicht mehr über den Text. Damit ist jede Rubrik erfasst,
  auch künftig neu angelegte.

### Geändert
- Alle Rubrikzeilen werden einheitlich in der Hausfarbe (`#003b73`) dargestellt
  statt in unterschiedlichen Kategoriefarben. Lange Rubriktexte brechen jetzt um,
  statt abgeschnitten zu werden.

### Migration
- Keine. Rein optische Änderung, keine Datenbankanpassung erforderlich.

## [1.6.0] – 2026-09-30

Umsetzung der Rückmeldungen aus dem Feedback-Formular (Stand 25.09.2026).

### Hinzugefügt
- **Nachtrag für frühere Tage**: In der Monatsübersicht gibt es die Schaltfläche
  **Nachtrag**. Darüber lässt sich ein beliebiges Datum der letzten 120 Tage
  wählen; angezeigt werden alle an diesem Tag fälligen Aufgaben mit Haken,
  Optionsauswahl und Bemerkungsfeld. Jede Änderung wird mit der Aktion
  `nachtrag.eintrag` im Änderungsprotokoll festgehalten (inkl. Bezugsdatum und
  Erfassungsdatum).
  *Rückmeldung: „Wie kann ich auf vorherige Tage zugreifen und hier noch etwas
  nachtragen? Dies scheint nicht zu funktionieren."*

### Geändert
- **Fixierte Zeilen und Spalten in der Monatsübersicht**: Die Spalte *Aufgabe*
  bleibt beim horizontalen Scrollen links stehen, die Kopfzeile mit den Tagen
  beim vertikalen Scrollen oben. Die Tabelle scrollt dafür in ihrem eigenen
  Bereich statt im äußeren Container.
  *Rückmeldung: „Kann man die Zeilen in der Übersicht fixieren? Man kann die
  Aufgaben und Tage beim Scrollen nicht mehr sehen."*
- **Probenannahmeplatz (g17)**: Die kombinierte Aufgabe
  *„Zentrifugen: Temperatursensor säubern Bestellung Magazin"* wurde in zwei
  eigenständige Punkte getrennt – *„Zentrifugen: Temperatursensor säubern"* und
  *„Bestellung Magazin (Probenannahme)"*.
  *Rückmeldung: „Du musst bitte die Bestellung in der Probenannahme und die
  Wartung der Zentrifugen trennen."*
- **Feste Wartungs-Wochentage** (Rückmeldungen von *yali*, 25.09.2026):
  | Gerät | wöchentlich | monatlich |
  | --- | --- | --- |
  | Euroimmun Analyzer I (g2) | Dienstag *(neu)* | Dienstag *(unverändert)* |
  | Hydrasys (g8) | Mittwoch *(neu)* | Mittwoch *(neu)* |
  | Phadia 250 (g10) | Freitag *(neu)* | Freitag *(unverändert)* |
- Neuer Zeitplan-Typ **„Wöchentlich (Dienstag)"** in Fälligkeitsprüfung,
  Farbschema, Tagesliste und Aufgabenübersicht ergänzt.

### Migration
Beim ersten Start nach dem Update laufen automatisch:
- Umbenennung der Zeitplan-Überschriften für g2, g8 und g10. Reines Umbenennen –
  Zeilenanzahl und -reihenfolge bleiben gleich, alle Haken und Bemerkungen
  bleiben an ihrer Aufgabe.
- Aufteilung der kombinierten g17-Aufgabe. Dabei entsteht **eine zusätzliche
  Zeile**; alle nachfolgenden `row_index`-Werte in `task_status`,
  `device_cell_status`, `device_task_remark` und `device_task_meta` werden in
  einer Transaktion mitverschoben, damit die Historie an der richtigen Aufgabe
  bleibt.

> ⚠️ **Vor dem Einspielen unbedingt ein Datenbank-Backup anlegen.**

---

## [1.5.0] – 2026-09-29

### Behoben
- **PDF-Export funktioniert wieder.** Er benötigte bisher eine LaTeX-Installation
  (`xelatex`) und die Vorlage `wartungsplan_template.Rmd`. Fehlte eines von
  beiden auf dem Server – der Normalfall – brach der Download mit
  `cannot open connection` ab oder lieferte nur eine HTML-Ersatzdatei.
  Das PDF wird jetzt direkt mit `cairo_pdf()` gezeichnet: **kein LaTeX,
  kein pandoc, keine `.Rmd`-Vorlage**.
- Aufgaben, die nicht mehr auf eine Seite passten, wurden bisher stillschweigend
  **weggelassen**. Sie werden jetzt auf Folgeseiten fortgesetzt; die
  Abschnittsüberschrift wird mit dem Zusatz *(Fortsetzung)* wiederholt.
- Der Haken für erledigte Aufgaben wird als Linienzug gezeichnet statt als
  Zeichen `✓`. Damit erscheint er auch dann korrekt, wenn die Schrift auf dem
  Server dieses Zeichen nicht enthält (bisher: leeres Kästchen). Er dient nur
  noch als Rückfallebene, wenn zu einem Eintrag kein Kürzel gespeichert ist.
- Zeichen, die R mangels passender Locale als Platzhalter `<U+00D8>` ausgibt
  (z. B. das Kürzel `Ø`), werden im PDF wieder korrekt dargestellt.
- Der CSV-Export wurde mit der Endung `.pdf` zum Download angeboten.

### Geändert
- Das PDF ist eine **Monatsübersicht**: alle Tage des Monats stehen
  nebeneinander auf einer Seite (Querformat A4). Zwischen den Kalenderwochen
  stehen Trennlinien, damit die breite Tabelle lesbar bleibt.
- In erledigten Tagesfeldern steht jetzt das **Namenskürzel der Person**,
  die abgezeichnet hat (aus `device_cell_status.updated_by`), statt eines
  Hakens. Die Schriftgröße passt sich automatisch an, damit auch längere
  Kürzel in die schmalen Tagesspalten passen.
- Kopfzeile mit Gerätename, Seriennummern, Monat, Legende der Kürzel,
  Unterschriftszeile und Seitenzahl.
- Wochenendspalten sind hinterlegt und im Kopf dunkler markiert.
- Die Zeilenhöhe passt sich der Aufgabenzahl an, damit möglichst wenige
  Seiten entstehen.
- Der **leere Wartungsplan** verwendet dieselbe Monatsübersicht.

### Hinzugefügt
- Beim **leeren Wartungsplan-PDF** sind jetzt Monat und Jahr wählbar
  (vorher immer der laufende Monat).
- Ein erfolgreicher PDF-Export wird als `export.pdf` im Änderungsprotokoll
  vermerkt.

### Entfernt
- Die Pakete `rmarkdown`, `knitr`, `kableExtra` und `pdftools` werden nicht
  mehr benötigt und nicht mehr geladen. Eine LaTeX-/TinyTeX-Installation auf
  dem Server ist damit überflüssig.

---

## [1.4.0] – 2026-09-22

### Hinzugefügt
- Änderungsprotokoll: **Verlaufsansicht** im Stil einer Commit-Historie –
  nach Tagen gruppiert, mit Aufgabenname, Vorher→Nachher-Diff, relativer
  Zeitangabe und farbcodierten Aktionssymbolen.
- Änderungsprotokoll: Volltextsuche, umschaltbare Anzeigegrenze,
  Kennzahlenleiste und Umschalter Verlauf/Tabelle.
- Protokolleinträge enthalten jetzt **Aufgabenname**, **Bezugsdatum** und
  **Zeilennummer** (neue Spalten `task_name`, `ref_date`, `row_index`).
- Die **Release-Historie** (`APP_RELEASES`) wird beim Start in das
  Änderungsprotokoll geschrieben – Software- und Fachhistorie in einer Ansicht.
- Einmalige **Übernahme der Bestandsdaten** aus `device_cell_status` und
  `device_task_remark`, gekennzeichnet als „Bestand".
- `check_db_env()`: verständliche Fehlermeldung, wenn Zugangsdaten fehlen.

### Geplant
- Bemerkungen an den Aufgabentext statt an die Zeilennummer binden,
  damit eingefügte/gelöschte Planzeilen alte Bemerkungen nicht verschieben.

---

## [1.4.0] – 2026-09-22

### Hinzugefügt
- **Änderungsprotokoll (Audit-Trail).** Neue Tabelle `app_audit_log` und
  zentrale Funktion `log_event()`. Protokolliert An-/Abmeldungen,
  fehlgeschlagene Anmeldeversuche sowie jedes Erstellen, Ändern und Löschen
  von Wartungseinträgen und Bemerkungen – jeweils mit Vorher-/Nachher-Wert.
- **Admin-Ansicht „Änderungsprotokoll“** mit Filtern (Zeitraum, Benutzer,
  Gerät, Aktion) und CSV-Export (UTF-8 mit BOM, Semikolon – Excel-tauglich).
- **Versionsanzeige** auf der Anmeldeseite; `APP_VERSION` wird in jede
  Protokollzeile geschrieben.
- **Neues Dashboard** auf der Geräte-Übersicht: Kachel
  „Überfällig von gestern“ und Fortschrittsbalken „Tagesfortschritt“.
- **„Als gelesen markieren“** für Bemerkungs-Hinweise – blendet einen Hinweis
  nur für die angemeldete Person aus (Tabelle `device_task_remark_ack`).

### Geändert
- Anmeldeseite: Wortmarke und sämtliche Symbole in **einer** Akzentfarbe
  (CSS-Variable `--login-accent`).
- „Checkliste“ aus dem Seitenmenü entfernt – der Zugang erfolgt über die
  Gerätekarten der Übersicht.

### Entfernt
- Kachel „Geräte erledigt“ aus der Geräte-Übersicht (war irreführend: sie
  zählte Geräte, nicht Aufgaben).

---

## [1.3.0] – 2026-09-15

### Hinzugefügt
- COBAS Pro I/II: Zeitpläne **„14-tägig (Mittwoch)“** (ungerade KW) und
  **„Monatlich (Mittwoch, alle 4 Wochen)“** inkl. automatischer Migration
  der bestehenden Abschnittsüberschriften.

### Behoben
- Hinweis-Dialog zeigte „Aufgabe 18“ ohne Aufgabennamen, wenn die
  Zeilennummer auf eine Abschnittsüberschrift zeigte. Der Dialog nennt jetzt
  Gerät, Datum, Abschnitt und Zeilennummer.

---

## [1.2.0] – 2026-09-08

### Geändert
- **Nur** der Code `NE – Nicht erledigt` erzeugt noch einen Hinweis bei der
  Anmeldung. Die Dokumentationscodes `WE`, `FT`, `Ø`, `W.e.`, `ne`, `D`, `sQ`
  werden in der Monatsübersicht vermerkt, lösen aber keinen Hinweis aus.
- `NE`-Schaltflächen werden rot hervorgehoben, solange die Meldung offen ist.
- Ein späterer abweichender Eintrag (✓, WE, FT, …) **überschreibt** die offene
  `NE`-Meldung automatisch (`resolved_at` / `resolved_by`); der Hinweis
  verschwindet, die Historie bleibt erhalten.
- „Erledigt“ im Hinweis-Dialog löscht die Bemerkung nicht mehr, sondern
  schließt sie – sie bleibt in der Monatsübersicht dokumentiert.

---

## Vorlage für neue Einträge

```markdown
## [X.Y.Z] – JJJJ-MM-TT

### Hinzugefügt
### Geändert
### Behoben
### Entfernt
### Sicherheit
```
