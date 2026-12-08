# =============================================================================
# 04_device_templates.R
# Per-device maintenance task templates.
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# =============================================================================


# =================== Helpers ===================
# Helper: compute invalid days for selected month/year
calc_invalid_days <- function(year, month) {
  # Calculate the number of days in the month
  if (month == 12) {
    next_month_start <- as.Date(sprintf("%04d-01-01", year + 1))
  } else {
    next_month_start <- as.Date(sprintf("%04d-%02d-01", year, month + 1))
  }
  current_month_start <- as.Date(sprintf("%04d-%02d-01", year, month))
  days_in_month <- as.integer(next_month_start - current_month_start)
  setdiff(1:31, 1:days_in_month)
}

# ---- Device-specific template ----

# Probenannahmeplatz (g17): Druckerstatus je Dienst als eigene tägliche Aufgabe.
G17_DRUCKER_OLD_HEADER <- "Druckerstatus aller Etikettendrucker 2X täglich kontrollieren (s. VA Etikettendrucker initialisieren)"
G17_DRUCKER_TD <- "Druckerstatus aller Etikettendrucker täglich kontrollieren (s. VA Etikettendrucker initialisieren) (Tagdienst)"
G17_DRUCKER_ND <- "Druckerstatus aller Etikettendrucker täglich kontrollieren (s. VA Etikettendrucker initialisieren) (Nachtdienst)"

build_initial_table <- function(device_id = NULL) {
  mk_row <- function(header = "", task = "") {
    tmp <- data.frame(
      Header = header,
      Task   = task,
      matrix("", nrow = 1, ncol = 31),
      stringsAsFactors = FALSE,
      check.names = FALSE
    )
    colnames(tmp) <- c("Header", "Task", as.character(1:31))
    tmp
  }
  
  # Default builder for other devices
  default_builder <- function(headers, row_counts) {
    rows <- NULL
    for (i in seq_along(headers)) {
      header <- headers[i]; count <- row_counts[i]
      rows <- rbind(rows, mk_row(header = header, task = ""))
      for (j in seq_len(count)) {
        rows <- rbind(rows, mk_row(header = "", task = ""))
      }
    }
    rows
  }
  
  #------------------Cobas u411 (SN 5637) /Schnellteste-------------------------
  
  # Custom single-column sequence for g1
  if (identical(device_id, "g1")) {
    rows <- NULL
    
    # Top header
    rows <- rbind(rows, mk_row(header = "Cobas u411 (SN 5637) /Schnellteste", task = ""))
    
    # Täglich header with its tasks (in order)
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Abfall entleeren"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrolle 08:00 Uhr"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrolle 18:00 Uhr"))
    
    # Montag und Donnerstag header with its task
    rows <- rbind(rows, mk_row(header = "Montag und Donnerstag", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigung und Wechsel Transporteinheit"))
    
    # Monatlich header with its task
    rows <- rbind(rows, mk_row(header = "Monatlich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Kalibration  (wird monatlich vom Gerät eingefordert)"))
    
    # Montag header with its task
    rows <- rbind(rows, mk_row(header = "Montag", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Drogentest-Kontrolle positiv/negativ im Wechsel"))
    
    # PFA section
    rows <- rbind(rows, mk_row(header = "PFA (SN 00398)", task = ""))
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Selbsttest"))
    rows <- rbind(rows, mk_row(header = "Monatlich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Trigger-Lösung erneuern"))
    
    # MC1 section
    rows <- rbind(rows, mk_row(header = "MC1", task = ""))
    rows <- rbind(rows, mk_row(header = "Monatlich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrolle N+P"))
    
    # Multiplate section
    rows <- rbind(rows, mk_row(header = "Multiplate  (SN 310071)", task = ""))
    rows <- rbind(rows, mk_row(header = "Am ersten Dienstag im Monat", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Liquid Control Set Level 1 und 2 laufen lassen (Durchführung siehe Anleitung Multiplate)"))
    
    # Kryoglobuline section
    rows <- rbind(rows, mk_row(header = "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Kryoglobuline ablesen und dokumentieren"))
    
    # Ensure column order: Header, Task, 1..31
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  #---------------Hämatologie (g7)───────────────────────────────────────────────────
  
  if (identical(device_id, "g7")) {
    rows <- NULL
    
    # ── Täglich ──────────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "XN1 / XN2 Shutdown + Neustart (6:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "SP50 Herunterfahren 1 + Neustart (6:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "Tosoh Herunterfahren + Neustart (6:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "DI-60 Neustart + Objektive putzen (6:30)"))
    rows <- rbind(rows, mk_row(header = "", task = "XN Check Level 3 (2:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "XN Check Level 1 (6:15)"))
    rows <- rbind(rows, mk_row(header = "", task = "XN Check BF Level 1 (Bis 7:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "XN Check Level 2 (15:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "XN Check BF Level 2 (Ab 15:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "Tosoh Kontrollen Level 1+2 (Bis 07:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "Tosoh Kontrollen Level 1+2 (Ab 15:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "DI-60 Zelllokalisation (Diff-Platz)"))
    
    # ── Wöchentlich, je nach tatsächlichem Wochentag ─────────────────────────
    # These four tasks were previously bundled under one generic "Wöchentlich"
    # header, which is only due on Mondays -- so on any other day, ALL FOUR
    # were hidden from the daily list (correctly not due-on-Monday-only tasks
    # like the Mittwoch/Donnerstag ones), and since they're also never
    # actually due on a Monday specifically, they'd never be recognized as
    # "missed" either. Splitting them into their real schedules fixes both.
    rows <- rbind(rows, mk_row(header = "Montag und Donnerstag", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Färbereihe erneuern"))
    
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Montag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Bestellung Diff-Platz"))
    
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Mittwoch)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Wöchentliche Wartung SP-50 + Straße Neustart (ab 6:00)"))
    
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Donnerstag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrollmaterial erneuern XN+XQ alle Level"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #-----------------------Hydrasys (g8)──────────────────────────────────────────────
  
  if (identical(device_id, "g8")) {
    rows <- NULL
    
    # ── Arbeitstäglich ───────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Arbeitstäglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Farblösungen und Reagenzien überprüfen"))
    rows <- rbind(rows, mk_row(header = "Nach jeder Migration", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigung der Migrationsfläche"))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigung des Elektrodenrahmens"))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigung der Antiserenmaske unter fließendem Wasser, anschließendes Spülen mit A.dest."))
    
    # ── Wöchentlich (Mittwoch) ────────────────────────────────────────────────
    # Rückmeldung: wöchentliche UND monatliche Wartung laufen hier immer mittwochs.
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Mittwoch)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Programm TANKREINIGUNG für den Färbetank starten"))
    rows <- rbind(rows, mk_row(header = "", task = "Schlauchsystem überprüfen"))
    rows <- rbind(rows, mk_row(header = "", task = "Gerät äußerlich reinigen"))
    
    # ── Monatlich (Mittwoch, alle 4 Wochen) ───────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich (Mittwoch, alle 4 Wochen)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Einlesen des Scan Control Film (Überprüfung der densitometrischen Auswertung)"))
    rows <- rbind(rows, mk_row(header = "", task = "Auswahl Programm → Test Pattern → Scann-Icon"))
    rows <- rbind(rows, mk_row(header = "", task = "Technikereinsatz / Wartung"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #-----------------------Optilite (g9)──────────────────────────────────────────
  
  if (identical(device_id, "g9")) {
    rows <- NULL
    
    # ── Arbeitstäglich ───────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Arbeitstäglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Morgens: Küvettenabfall, Flüssigabfall leeren"))
    rows <- rbind(rows, mk_row(header = "", task = "Füllstand der Reagenzien prüfen"))
    rows <- rbind(rows, mk_row(header = "", task = "Systemvorbereitung"))
    rows <- rbind(rows, mk_row(header = "", task = "Abends: Tagesdaten löschen"))
    rows <- rbind(rows, mk_row(header = "", task = "\u201eWaschen vor Beenden\u201c durchführen"))
    rows <- rbind(rows, mk_row(header = "", task = "Bildschirm ausschalten (Schalter a. Rückseite)"))
    
    # ── Wöchentlich (Freitags) ──────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Freitag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Sichern der Datenbank auf USB-Stick"))
    rows <- rbind(rows, mk_row(header = "", task = "Küvettenabfallbehälter auswaschen"))
    rows <- rbind(rows, mk_row(header = "", task = "Reagenzteller entnehmen, Kondenswasser aufwischen; Reagenzien in die Kühlzelle"))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigen der Nadeln und des Mischers"))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigen der Waschstationen"))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigung der Luftfilter, linke und rechte Seite"))
    rows <- rbind(rows, mk_row(header = "", task = "Erst Software, dann Optilite ausschalten"))
    
    # ── Monatlich ────────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Am ersten Freitag im Monat", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigen des Inkubators"))
    rows <- rbind(rows, mk_row(header = "", task = "Behälter für Flüssigabfall ausspülen (s. Kurzanleitung)"))
    rows <- rbind(rows, mk_row(header = "", task = "Wasserbehälter reinigen (s. Kurzanleitung)"))
    
    # ── Gelegentlich (bei Bedarf) ────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Bei Bedarf", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Touchscreen reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Segmente reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Oberfläche abwischen"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #-----------------------Phadia 250 (g10)──────────────────────────────────────────
  
  if (identical(device_id, "g10")) {
    rows <- NULL
    
    # ── Arbeitstäglich ───────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Arbeitstäglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Küvettenabfall, Flüssigabfall leeren, Füllstände prüfen"))
    rows <- rbind(rows, mk_row(header = "", task = "Systemvorbereitung"))
    rows <- rbind(rows, mk_row(header = "", task = "Tägliches Spülen (Lauf beenden)"))
    rows <- rbind(rows, mk_row(header = "", task = "Außenfläche bei Bedarf reinigen: Außenfläche mit trockenem Tuch, Rack-Modul mit 70% Alkohol"))
    
    # ── Wöchentlich (Freitag) ────────────────────────────────────────────────
    # Rückmeldung: wöchentliche UND monatliche Wartung laufen hier immer freitags.
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Freitag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Erweitertes Spülen"))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigen der Wasch-, Spüllösungs- und Abfallflaschen"))
    rows <- rbind(rows, mk_row(header = "", task = "Außenfläche reinigen: siehe tägl. Wartung"))
    rows <- rbind(rows, mk_row(header = "", task = "Phadia-Prime-PC herunterfahren"))
    
    # ── Monatlich: alle 4 Wochen, immer Freitags (nächste: 11.09.) ───────────
    rows <- rbind(rows, mk_row(header = "Monatlich (Freitag, alle 4 Wochen)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Erweitertes monatl. Spülen mit Maintenace Solution"))
    rows <- rbind(rows, mk_row(header = "", task = "Monatl. Wartung entsprechend Anleitung im PC"))
    rows <- rbind(rows, mk_row(header = "", task = "Wash- u. Rinse-Kanister gründlich reinigen u. trocken"))
    rows <- rbind(rows, mk_row(header = "", task = "Gerät initialisieren"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  
  #-------Sysmex XP300 MVZ Onko Ambulanz (g12) ───────────────────────────────────────
  
  if (identical(device_id, "g12")) {
    rows <- NULL
    
    # ── Täglich ──────────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Shutdown (nach der Routine)"))
    rows <- rbind(rows, mk_row(header = "", task = "Wasserfalle kontrollieren + entleeren (nach der Routine)"))
    rows <- rbind(rows, mk_row(header = "", task = "morgens Kontrollmessung Level low"))
    rows <- rbind(rows, mk_row(header = "", task = "mittags Kontrollmessung Level normal oder high"))
    rows <- rbind(rows, mk_row(header = "", task = "(wöchentlicher Wechsel)"))
    
    
    # ── Wöchentlich ───────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Freitag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Auffangschale reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Meßwandlerkammer reinigen"))
    
    
    # ── Wöchentlich ───────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich oder alle 2500 Proben", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Abfallkammer reinigen"))
    
    
    # ── Alle 3 Monaten ────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Alle 3 Monate oder alle 7500 Proben", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Probendosierventil reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "(Jan./April/Juli/Okt.)"))
    
    # ── Wartung bei Bedarf	────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wartung bei Bedarf", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Kapillare der Messwandler reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Scherventil reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Automat. Spülung"))
    
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #------- Sysmex XP300 MVZ-DEL(g13) ───────────────────────────────────
  
  if (identical(device_id, "g13")) {
    rows <- NULL
    
    # ── Täglich ──────────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Shutdown (nach der Routine)"))
    rows <- rbind(rows, mk_row(header = "", task = "Wasserfalle kontrollieren + entleeren (nach der Routine)"))
    rows <- rbind(rows, mk_row(header = "", task = "morgens Kontrollmessung Level low"))
    rows <- rbind(rows, mk_row(header = "", task = "mittags Kontrollmessung Level normal oder high"))
    rows <- rbind(rows, mk_row(header = "", task = "(wöchentlicher Wechsel)"))
    
    
    # ── Wöchentlich ───────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Freitag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Auffangschale reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Meßwandlerkammer reinigen"))
    
    
    # ── Wöchentlich ───────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich oder alle 2500 Proben", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Abfallkammer reinigen"))
    
    
    # ── Alle 3 Monaten ────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Alle 3 Monate oder alle 7500 Proben", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Probendosierventil reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "(Jan./April/Juli/Okt.)"))
    
    # ── Wartung bei Bedarf	────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wartung bei Bedarf", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Kapillare der Messwandler reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Scherventil reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Automat. Spülung"))
    
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #--------Sysmex XQ-320 Onko-Ambulanz, Kinderambulanz (g14)────────────────────
  
  
  if (identical(device_id, "g14")) {
    rows <- NULL
    
    # ── Täglich ──────────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "07:00 – 08:00 Uhr Kontrolle LOW
und zusätzlich NORMAL/HIGH im wöchentlichen Wechsel"))
    rows <- rbind(rows, mk_row(header = "", task = "12:00 – 13:00 Uhr Kontrolle LOW"))
    rows <- rbind(rows, mk_row(header = "", task = "Nach der Routine: Shutdown (ohne CellClean)"))
    rows <- rbind(rows, mk_row(header = "", task = "Abfallkanister leeren"))
    
    
    # ── Wöchentlich ───────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Montag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrollen erneuen"))
    
    # ── Wöchentlich ───────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich (Freitag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Routinereinigung vor Herunterfahren (mit CellClean)"))
    
    
    # ── Wartung bei Bedarf	────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wartung bei Bedarf", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Austausch des Abfallbehälters"))
    rows <- rbind(rows, mk_row(header = "", task = "Spülen der Abfallkammer"))
    rows <- rbind(rows, mk_row(header = "", task = "Automatische Spülung"))
    rows <- rbind(rows, mk_row(header = "", task = "Ablassen der Probe aus RBC-Isolationskammer"))
    rows <- rbind(rows, mk_row(header = "", task = "Entfernen einer Verstopfung im RBC-Detektor"))
    rows <- rbind(rows, mk_row(header = "", task = "Spülen der Kapillare im RBC-Detektor"))
    rows <- rbind(rows, mk_row(header = "", task = "Spülen der Durchflusszelle"))
    rows <- rbind(rows, mk_row(header = "", task = "Entfernen der Luftblasen aus der Durchflusszelle"))
    rows <- rbind(rows, mk_row(header = "", task = "Einstellung Druck/Vakuum"))
    
    
    
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #----------Sysmex XQ-320 (g15)────────────────────────────────────────────────
  
  
  if (identical(device_id, "g15")) {
    rows <- NULL
    
    # ── Täglich (ZL) ─────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich (ZL)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Shutdown (6:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "Abfallbehälter prüfen, ggf. leeren (6:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrolle low (6:15)"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrolle normal (12:00)"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrolle high (15:00)"))
    
    # MVZ Del
    rows <- rbind(rows, mk_row(header = "", task = "MVZ Del QC Validation (Tel. siehe Aushang) – Low + high/normal (7–9 Uhr)"))
    rows <- rbind(rows, mk_row(header = "", task = "MVZ Del QC Validation (Tel. siehe Aushang) – Low (12–14 Uhr)"))
    
    # Tag.Kli. Onko
    rows <- rbind(rows, mk_row(header = "", task = "Tag.Kli. Onko QC Validation (Tel. siehe Aushang) – Low + high/normal (7–9 Uhr)"))
    rows <- rbind(rows, mk_row(header = "", task = "Tag.Kli. Onko QC Validation (Tel. siehe Aushang) – Low (12–14 Uhr)"))
    
    # Kikra Ambulanz
    rows <- rbind(rows, mk_row(header = "", task = "Kikra Ambulanz QC Validation (Tel. siehe Aushang) – Low + high/normal (7–9 Uhr)"))
    rows <- rbind(rows, mk_row(header = "", task = "Kikra Ambulanz QC Validation (Tel. siehe Aushang) – Low (12–14 Uhr)"))
    
    # ── Wöchentlich (Freitag) ────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Freitag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Shutdown + Routinereinigung (Freitag, 6:00)"))
    
    # ── Wartung bei Bedarf (ZL) ──────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Bei Bedarf", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Austausch des Abfallbehälters"))
    rows <- rbind(rows, mk_row(header = "", task = "Spülen der Abfallkammer"))
    rows <- rbind(rows, mk_row(header = "", task = "Automatische Spülung"))
    rows <- rbind(rows, mk_row(header = "", task = "Ablassen der Probe aus RBC-Isolationskammer"))
    rows <- rbind(rows, mk_row(header = "", task = "Entfernen einer Verstopfung im RBC-Detektor"))
    rows <- rbind(rows, mk_row(header = "", task = "Spülen der Kapillare im RBC-Detektor"))
    rows <- rbind(rows, mk_row(header = "", task = "Spülen der Durchflusszelle"))
    rows <- rbind(rows, mk_row(header = "", task = "Entfernen der Luftblasen aus der Durchflusszelle"))
    rows <- rbind(rows, mk_row(header = "", task = "Einstellung Druck/Vakuum"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #----------ROTEM Sigma (g11) ─────────────────────────────────────────────────
  
  if (identical(device_id, "g11")) {
    rows <- NULL
    
    # ── Wöchentliche Kontrollzyklen (Mo / Di / Do / Sa) ───────────────────────
    rows <- rbind(rows, mk_row(header = "Montag", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Start > System > QC (mechanische Kontrolle)"))
    rows <- rbind(rows, mk_row(header = "", task = "Rotrol N Sigma / HEPTEM"))
    
    rows <- rbind(rows, mk_row(header = "Dienstag", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Rotrol N Sigma / APTEM"))
    
    rows <- rbind(rows, mk_row(header = "Donnerstag", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Rotrol P Sigma / HEPTEM"))
    
    rows <- rbind(rows, mk_row(header = "Samstag", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Rotrol P Sigma / APTEM"))
    
    # ── Monatlich ─────────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = paste(
      "Datenbackup: Messmodul beenden \u2192 Ger\u00e4teeinstellung \u2192",
      "USB Stick rechts in das Ger\u00e4t stecken \u2192 Backup \u2192",
      "USB Backup starten \u2192 ok \u2192 warten bis es fertig ist \u2192",
      "beenden \u2192 USB Stick entfernen"
    )))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #----------CS1 (g6)────────────────────────────────────────────────
  
  if (identical(device_id, "g6")) {
    rows <- NULL
    
    # ── Täglich ─────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Herunterfahren der IPU inklusive Pipettor spülen"))
    rows <- rbind(rows, mk_row(header = "", task = "Verbrauchte Küvetten entsorgen"))
    rows <- rbind(rows, mk_row(header = "", task = "Flüssigkeitsfalle überprüfen"))
    rows <- rbind(rows, mk_row(header = "", task = "Küvetten auffüllen"))
    rows <- rbind(rows, mk_row(header = "", task = "OVB erneuern"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrollen 08:00 Uhr"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrollen 18:00 Uhr"))
    
    
    # ── Wöchentlich (Montag) ─────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Montag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Bestellung Verbrauchsmaterial"))
    
    # ── Wöchentlich (Mittwoch) ───────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Mittwoch)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Abfallbeutel erneuern"))
    rows <- rbind(rows, mk_row(header = "", task = "Analysator reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Filter reinigen"))
    
    
    # ── Monatlich ─────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich (Mittwoch, mit Wochenwartung)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "PC herunterfahren und Gerät ausschalten"))
    rows <- rbind(rows, mk_row(header = "", task = "Daten-Back-Up erstellen"))
    rows <- rbind(rows, mk_row(header = "", task = "Spülkanister spülen"))
    
    # ── Bei Bedarf ───────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Bei Bedarf", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Technikereinsatz / Wartung, aktuelle Chargendaten laden"))
    rows <- rbind(rows, mk_row(header = "", task = "Fotometerlampe kalibrieren/wechseln & Alle 1000 Std. (ca. 5 Wochen)"))
    
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #----------CS2 (g16)────────────────────────────────────────────────
  
  if (identical(device_id, "g16")) {
    rows <- NULL
    
    # ── Täglich ─────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Herunterfahren der IPU inklusive Pipettor spülen"))
    rows <- rbind(rows, mk_row(header = "", task = "Verbrauchte Küvetten entsorgen"))
    rows <- rbind(rows, mk_row(header = "", task = "Flüssigkeitsfalle überprüfen"))
    rows <- rbind(rows, mk_row(header = "", task = "Küvetten auffüllen"))
    rows <- rbind(rows, mk_row(header = "", task = "OVB erneuern"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrollen 08:00 Uhr"))
    rows <- rbind(rows, mk_row(header = "", task = "Kontrollen 18:00 Uhr"))
    
    
    # (Bestellung Verbrauchsmaterial: nur noch bei CS 1, 1.11.0)
    
    # ── Wöchentlich (Donnerstag) ─────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Donnerstag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Abfallbeutel erneuern"))
    rows <- rbind(rows, mk_row(header = "", task = "Analysator reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Filter reinigen"))
    
    # ── Monatlich ─────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich (Donnerstag, mit Wochenwartung)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "PC herunterfahren und Gerät ausschalten"))
    rows <- rbind(rows, mk_row(header = "", task = "Daten-Back-Up erstellen"))
    rows <- rbind(rows, mk_row(header = "", task = "Spülkanister spülen"))
    
    # ── Bei Bedarf ───────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Bei Bedarf", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Fotometerlampe kalibrieren/wechseln & Alle 1000 Std. (ca. 5 Wochen)"))
    
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #----------Cobas 8100 (g3) ──────────────────────────────────────────────
  
  if (identical(device_id, "g3")) {
    rows <- NULL
    
    # ── Täglich ──────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "BCL: Kontrolle u. ggf. Auffüllen des Behälters für Aliquotröhrchen"))
    rows <- rbind(rows, mk_row(header = "", task = "AQM: Überprüfen auf Undichtigkeiten („Leak-Check“)"))
    rows <- rbind(rows, mk_row(header = "", task = "RSS: Überprüfen der Verschlussanzahl u. ggf. Auffüllen des Behälters für Verschlüsse"))
    
    # ── Wöchentlich ─────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Cobas 8100: Herunterfahren / Daten löschen, montags (in der Nacht auf Dienstag)"))
    rows <- rbind(rows, mk_row(header = "", task = "IPB: Kontrolle und ggf. Reinigung des Röhrchen-Greiferarms"))
    rows <- rbind(rows, mk_row(header = "", task = paste(
      "ACU1: Kontrolle und ggf. Reinigung des Staubfilters /",
      "Kontrolle und ggf. Reinigung des Röhrchen-Greiferarms /",
      "Kontrolle des Ablaufschlauchs und Entwässern der Rotorkammer"
    )))
    rows <- rbind(rows, mk_row(header = "", task = paste(
      "ACU2: Kontrolle und ggf. Reinigung des Staubfilters /",
      "Kontrolle und ggf. Reinigung des Röhrchen-Greiferarms /",
      "Kontrolle des Ablaufschlauchs und Entwässern der Rotorkammer"
    )))
    rows <- rbind(rows, mk_row(header = "", task = paste(
      "SCM: Kontrolle und ggf. Reinigung des Staubfilters /",
      "Kontrolle und ggf. Reinigung des Röhrchen-Greifarms"
    )))
    rows <- rbind(rows, mk_row(header = "", task = paste(
      "AQM: Reinigen der Tropfenfänger /",
      "Reinigen der Spitzenentferner /",
      "Reinigen des Festabfallbehälters"
    )))
    rows <- rbind(rows, mk_row(header = "", task = "OBS: Kontrolle und Reinigung des Röhrchen-Greifarms"))
    rows <- rbind(rows, mk_row(header = "", task = "P501: Abfallschacht reinigen"))
    
    # ── Monatlich ────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "ACU1: Kontrolle und Reinigung der Zentrifugenbecher"))
    rows <- rbind(rows, mk_row(header = "", task = "ACU2: Kontrolle und Reinigung der Zentrifugenbecher"))
    rows <- rbind(rows, mk_row(header = "", task = paste(
      "DSP: Reinigen des Drehgreifers /",
      "Reinigen des Abfallschachts /",
      "Reinigen des Festabfallbehälters"
    )))
    rows <- rbind(rows, mk_row(header = "", task = paste(
      "Sonstige Wartungsaktionen: Reinigen von Racks /",
      "Reinigen von Racktrays /",
      "Reinigen von Probentrays /",
      "Reinigen der Außenfläche des Gerätes und der Verbindungskomponenten"
    )))
    
    # ── Bei Bedarf ───────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Bei Bedarf", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "P501: Stopfenabfall austauschen / Oberflächen reinigen"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #----------COBAS Pro I (g4) und COBAS Pro II (g5) ────────────────────────────
  # Beide Geräte teilen sich denselben Wartungsplan, Unterschiede:
  #   Pro I  : grosses Waschrack + Herunterfahren = Mittwoch frueh
  #            kleines Waschrack entfaellt mittwochs
  #            BRF-Modul 1
  #   Pro II : grosses Waschrack + Herunterfahren = Montag frueh
  #            kleines Waschrack entfaellt montags
  #            BRF-Modul 2
  
  if (identical(device_id, "g4") || identical(device_id, "g5")) {
    is_pro1   <- identical(device_id, "g4")
    big_day   <- if (is_pro1) "Mittwoch" else "Montag"
    skip_day  <- if (is_pro1) "mittwochs" else "montags"
    brf_no    <- if (is_pro1) "1" else "2"
    
    rows <- NULL
    
    # ── Täglich ──────────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Datenarchiv, Routineabschluss vom Vortag (ND, Wartungspunkt 31)"))
    rows <- rbind(rows, mk_row(header = "", task = sprintf(
      "c503 kleines grünes Waschrack starten. Entfällt %s, da grosses Waschrack läuft. (ND)",
      skip_day)))
    rows <- rbind(rows, mk_row(header = "", task = "ISE + c503 Probennadel waschen (Wartungspunkt 18, ND)"))
    
    # ── Wöchentlich (Pro I Mittwoch / Pro II Montag) ─────────────────────────
    # Der Wochentag steht im Header, sonst loest "Woechentlich" auf Montag auf
    # und die Aufgaben fehlten bei Pro I mittwochs in der Tagesliste.
    rows <- rbind(rows, mk_row(header = sprintf("Wöchentlich (%s)", big_day), task = ""))
    rows <- rbind(rows, mk_row(header = "", task = sprintf("Herunterfahren (%s früh, ND)", big_day)))
    rows <- rbind(rows, mk_row(header = "", task = sprintf(
      "c503 grosses grünes Waschrack starten (%s früh, ND)", big_day)))
    
    # ── Wöchentlich, mittwochs (TD) ──────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Mittwoch, TD)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "ISE + c503 + e801 Spülstationen reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "ISE: Sipper und Vakuum-Nadel reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Reagenz- und Probennadeln mit a.d. reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Küvettenwaschnadeln optisch prüfen, nur ggf. reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Küvettendeckel optisch prüfen, nur ggf. reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Inkubationsteller optisch prüfen, nur ggf. reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Abfluss für hochkonz. Abfall optisch prüfen, ggf. reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "e801 Pro-/CleanCell Ansaugrohre nur optisch prüfen"))
    rows <- rbind(rows, mk_row(header = "", task = "e801 Probennadel mit a.d. reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "e801 Inkubationsteller optisch prüfen, nur ggf. reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "e801 Assay-Cup-Mischer optisch prüfen, nur ggf. reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "e801 Mikropartikelmischer reinigen"))
    rows <- rbind(rows, mk_row(header = "", task = "Neue Chargen von Ko/Kal installieren + alte löschen"))
    rows <- rbind(rows, mk_row(header = "", task = sprintf(
      "BRF-Modul %s: Reinigung des Röhrchen-Greiferarms", brf_no)))
    
    # ── 14-tägig (Mittwoch) ──────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "14-tägig (Mittwoch)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "e801 Messzellreinigung (Dauer ca. 25 Min.)"))
    rows <- rbind(rows, mk_row(header = "", task = "Verfallsdaten von Ko/Kal/Reagenzien in der Kühlzelle überprüfen"))
    
    # ── Monatlich (Mittwoch, alle 4 Wochen) ──────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Monatlich (Mittwoch, alle 4 Wochen)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "ISE Mischkammer nur optisch prüfen"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Austausch der Fotometerlampe und der Küvetten (gemäss Wartungspunkt Nr. 45)"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Reinigen der Luftfilter (Vordertüren + Rackbereich)"))
    rows <- rbind(rows, mk_row(header = "", task = "ISE Schlauchsystem waschen"))
    rows <- rbind(rows, mk_row(header = "", task = "NaCl-Kartusche tauschen (letzte Woche des Monats)"))
    
    # ── Elektrodenaustausch (Wartungspunkt 39) ───────────────────────────────
    rows <- rbind(rows, mk_row(header = "Elektrodenaustausch (Wartungspunkt 39)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Austausch ISE-Na+, K+, Cl- Elektrode (ca. alle 2 Monate) – zuletzt getauscht am:"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Austausch ISE-Sipper- + Quetschschlauch (alle 3 Monate) – zuletzt getauscht am:"))
    rows <- rbind(rows, mk_row(header = "", task = "c503 Austausch ISE-Referenzelektrode (alle 6 Monate) – zuletzt getauscht am:"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  
  #-----------------------Euroimmun Analyzer I (g2)─────────────────────────────
  
  if (identical(device_id, "g2")) {
    rows <- NULL
    
    # ── Arbeitstäglich ───────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Arbeitstäglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Füllstand der Systemflüssigkeit (Kanister unter dem Tisch) prüfen, ggf. mit A.dest auffüllen"))
    rows <- rbind(rows, mk_row(header = "", task = "Vor Analyse: Washer Check starten"))
    rows <- rbind(rows, mk_row(header = "", task = "Nach Analyse: Behälter mit Puffer durch Ersatzgefäße mit A.dest ersetzen und Rinse daily starten"))
    rows <- rbind(rows, mk_row(header = "", task = "Flüssig-Abfallkanister kontrollieren/entleeren"))
    
    # ── Wöchentlich (Dienstag) ───────────────────────────────────────────────
    # Rückmeldung: wöchentliche UND monatliche Wartung laufen auf diesem Gerät
    # immer dienstags.
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Dienstag)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Dekontaminieren der Waschstation + Selbsttes"))
    rows <- rbind(rows, mk_row(header = "", task = "Die 4 Vorratsbehälter reinigen, mit A.dest füllen. Maintenance weekly starten"))
    rows <- rbind(rows, mk_row(header = "", task = "Spitzenabwurframpe desinfizieren"))
    rows <- rbind(rows, mk_row(header = "", task = "Abfallkanister entleeren, desinfizieren und spülen"))
    rows <- rbind(rows, mk_row(header = "", task = "Reinigen und desinfizieren der Geräteoberflächen"))
    
    # ── Monatlich: alle 4 Wochen, immer Dienstags (letzte: 01.09.) ───────────
    rows <- rbind(rows, mk_row(header = "Monatlich (Dienstag, alle 4 Wochen)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Vorratsbehälter m. Reinigungslösung füllen + Maintenance monthly ausführen"))
    rows <- rbind(rows, mk_row(header = "", task = "Vorratsbehälter mit A.dest ausspülen und befüllen Rinse monthly"))
    rows <- rbind(rows, mk_row(header = "", task = "Systemflüssigkeitsbehälter desinfizieren, anschließend gründlich mit A.dest spülen + mit A.dest neu befüllen"))
    rows <- rbind(rows, mk_row(header = "", task = "Pipettorspitze m. fusselfreien Tuch und Ethanol reinigen"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  #---------------------Probenannahmeplatz (g17)---------------------------------------
  
  if (identical(device_id, "g17")) {
    rows <- NULL
    
    # ── Täglich ────────────────────────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Kartenleser säubern"))
    rows <- rbind(rows, mk_row(header = "", task = "2 PC'S morgens herunterfahren und wieder starten"))
    rows <- rbind(rows, mk_row(header = "", task = "Kühlschranktemperaturen dokumentieren Annahme und Magazin"))
    
    # ── Wöchentlich (Mittwoch) ─────────────────────────────────────────────
    # Rückmeldung aus dem Labor: Bestellung (Probenannahme) und Wartung der
    # Zentrifugen sind zwei getrennte Tätigkeiten und werden deshalb als zwei
    # eigenständige Punkte geführt.
    rows <- rbind(rows, mk_row(header = "Wöchentlich (Mittwoch)", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Zentrifugen: Temperatursensor säubern"))
    rows <- rbind(rows, mk_row(header = "", task = "Bestellung Magazin (Probenannahme)"))
    
    # ── Am ersten Freitag im Monat ───────────────────────────────────────────
    rows <- rbind(rows, mk_row(header = "Am ersten Freitag im Monat", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Zentrifugen: Reinigung und Desinfektion"))
    
    # ── Quartalsweise (Jan/April/Juli/Oktober) ──────────────────────────────
    rows <- rbind(rows, mk_row(header = "Quartalsweise", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Zentrifugen: Tragbolzen fetten"))
    
    # ── Druckerstatus: 2x täglich, je Dienst eine eigene Aufgabe ────────────
    # Rückmeldung aus dem Labor: der Druckerstatus wird je Dienst (Tagdienst /
    # Nachtdienst) einzeln abgehakt. Gleiche Zeilenpositionen wie der frühere
    # Hinweisblock, damit bestehende Haken und Bemerkungen erhalten bleiben
    # (Umbenennung gespeicherter Tabellen in load_device_table()).
    rows <- rbind(rows, mk_row(header = "Täglich", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = G17_DRUCKER_TD))
    rows <- rbind(rows, mk_row(header = "", task = G17_DRUCKER_ND))
    
    # ── Always-visible notes (not tied to a due-date schedule) ──────────────
    rows <- rbind(rows, mk_row(header = "O neg-Konserven werden 14 Tage vor dem Verfall an das DRK zurückgeschickt. Datum bitte markieren.", task = ""))
    rows <- rbind(rows, mk_row(header = "", task = "Datum markieren"))
    
    rows <- rows[, c("Header", "Task", as.character(1:31)), drop = FALSE]
    return(rows)
  }
  
  default_builder(c("Täglich", "Wöchentlich", "14-tägig", "Monatlich", "Bei Bedarf"),
                  c(3, 13, 3, 5, 4))
}

# Templates are fixed code, so each device's template is built once per R
# process and then reused. load_device_table() and the dashboard call this
# for every device on every load; building one takes 6-35 ms (many rbind()
# calls), which added up noticeably. Data frames are copied on modification
# in R, so callers changing the returned table never touch the cache.
.template_cache <- new.env(parent = emptyenv())
create_initial_table <- function(device_id = NULL) {
  key <- if (is.null(device_id)) ".default" else as.character(device_id)
  if (!exists(key, envir = .template_cache, inherits = FALSE))
    assign(key, build_initial_table(device_id), envir = .template_cache)
  get(key, envir = .template_cache, inherits = FALSE)
}

