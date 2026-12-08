# =============================================================================
# 07_table_helpers.R
# Overlay builders and per-cell locking for the Handsontable month grid.
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# =============================================================================


# ---- Overlay builder for export ----
build_overlayed_table <- function(df, cell_status_df) {
  out <- df
  if (!nrow(cell_status_df)) return(order_cols(out))
  
  for (i in seq_len(nrow(cell_status_df))) {
    r <- cell_status_df$row_index[i]
    d <- as.character(cell_status_df$day[i])
    if (r >= 1 && r <= nrow(out) && d %in% names(out) && out$Header[r] == "") {
      out[r, d] <- cell_status_df$value_text[i]
    }
  }
  
  # Clean up data for PDF export - remove empty columns and ensure proper encoding
  # Replace any problematic characters
  out[] <- lapply(out, function(x) {
    if (is.character(x)) {
      # Convert to UTF-8 and replace problematic characters
      x <- iconv(x, to = "UTF-8", sub = "")
      # Replace checkmarks with simpler character if needed
      x <- gsub("\u2713", "X", x)  # Replace checkmark with X
      return(x)
    }
    return(x)
  })
  
  order_cols(out)
}

# Every header text that represents an actual schedule. Kept in sync with
# is_header_due_on() in the server and the sched_styles map in the daily
# task list.
# (Defined at top level so the Monatsuebersicht grid can use it too.)
SCHEDULE_HEADER_NAMES <- c(
  "Täglich", "Täglich (ZL)", "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)",
  "Montag und Donnerstag",
  "Wöchentlich", "Wöchentlich (Montag)", "Wöchentlich (Dienstag)",
  "Wöchentlich (Mittwoch)",
  "Wöchentlich (Mittwoch, TD)",
  "Wöchentlich (Donnerstag)", "Wöchentlich (Freitag)",
  "Wöchentlich (Freitag, ZL)", "14-tägig", "14-tägig (Mittwoch)",
  "Monatlich", "Monatlich (Freitag)", "Monatlich oder alle 2500 Proben",
  "Quartalsweise", "Alle 3 Monate oder alle 7500 Proben",
  "Am ersten Dienstag im Monat", "Am ersten Freitag im Monat",
  "Monatlich (Freitag, alle 4 Wochen)", "Monatlich (Dienstag, alle 4 Wochen)",
  "Monatlich (Mittwoch, alle 4 Wochen)",
  "Monatlich (Mittwoch, mit Wochenwartung)", "Monatlich (Donnerstag, mit Wochenwartung)",
  "Bei Bedarf", "Wartung bei Bedarf", "Nach jeder Migration:",
  "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"
)
# Schedules with no real due date ("as needed") -- never due, never overdue.
SCHEDULE_HEADERS_NO_DUE_DATE <- c("Bei Bedarf", "Wartung bei Bedarf")

# ---- Kalender neben den taeglichen Aufgaben (1.10.0) --------------------------
# Rubriken werden zu Familien zusammengefasst; Farben wie die Abschnitte der
# Tagesliste (bewusst ohne Ampelfarben).
SCHEDULE_FAMILY_LABELS <- c(weekly = "Wöchentlich", biweekly = "14-tägig",
                            monthly = "Monatlich", quarterly = "Quartalsweise")
SCHEDULE_FAMILY_COLORS <- c(weekly = "#42a5f5", biweekly = "#5c6bc0",
                            monthly = "#b064c4", quarterly = "#8d6e63")
# Vorschlag B (1.10.0): dieselben Familienfarben in der Monatsuebersicht.
# Dunkel = Rubrikzeile (weisse Schrift), hell = an diesem Tag faellig.
# Ampelfarben bleiben frei: gruen nur fuer erledigt, rot nur fuer nicht
# erledigt / ueberfaellig, gelb wird nicht mehr fuer "faellig" benutzt.
# Gleiche Grundfarbe wie die Abschnittskoepfe in "Taegliche Aufgaben"
# (sched_styles), damit beide Ansichten gleich aussehen.
SCHEDULE_FAMILY_DARK <- c(weekly = "#1e88e5", biweekly = "#3949ab",
                          monthly = "#b064c4", quarterly = "#6d4c41")
SCHEDULE_DAILY_COLOR    <- "#455a64"   # Taeglich (schiefergrau)
SCHEDULE_ASNEEDED_COLOR <- "#90a4ae"   # Bei Bedarf (hellgrau)
# 1.11.1: kraeftiger (die alten Toene #d6e9fb / #dfe3f5 / #f0dcf5 / #eadfd9
# waren in Legende und Tabelle kaum zu sehen).
SCHEDULE_FAMILY_TINT <- c(weekly = "#bbdefb", biweekly = "#c5cae9",
                          monthly = "#e6c3ef", quarterly = "#d7ccc8")
DONE_CELL_GREEN  <- "#c8e6c9"
WEEKEND_CELL_GREY <- "#eeeeee"
# Legende der Monatsuebersicht: Kaestchen in genau den Farben der Tabelle
# (Fuellung hell, Rand in der Rubrikfarbe), damit beide nie auseinanderlaufen.
due_legend_swatch <- function(fill, border = NULL) {
  tags$span(class = "sw", style = sprintf("background:%s;%s", fill,
    if (is.null(border)) "" else sprintf(" border:2px solid %s;", border)))
}
due_legend_ui <- function() {
  fam <- c("weekly", "biweekly", "monthly", "quarterly")
  lab <- c(weekly = "wöchentlich", biweekly = "14-tägig",
           monthly = "monatlich", quarterly = "quartalsweise")
  items <- unlist(lapply(fam, function(f) list(
    due_legend_swatch(SCHEDULE_FAMILY_TINT[[f]], SCHEDULE_FAMILY_DARK[[f]]),
    lab[[f]])), recursive = FALSE)
  do.call(tags$div, c(list(class = "due-legend",
    tags$span(style = "font-weight:600;", "Fällig:")), items, list(
    due_legend_swatch(DONE_CELL_GREEN, "#2e7d32"), "erledigt (auch vorzeitig)",
    due_legend_swatch(WEEKEND_CELL_GREY), "Wochenende",
    tags$span(style = "color:#1565c0; font-weight:700; margin-left:10px;", "\u270e"),
    " Bemerkung")))
}
# Farbe einer Rubrikzeile in der Monatsuebersicht (sonst Markenblau).
schedule_header_color <- function(hdr, default = "#003b73") {
  h <- trimws(as.character(hdr %||% ""))
  if (length(h) == 1L && !is.na(h)) {
    if (startsWith(h, "Täglich")) return(SCHEDULE_DAILY_COLOR)
    if (h %in% c("Bei Bedarf", "Wartung bei Bedarf", "Nach jeder Migration:"))
      return(SCHEDULE_ASNEEDED_COLOR)
  }
  f <- schedule_family(h)
  if (is.na(f)) default else unname(SCHEDULE_FAMILY_DARK[f])
}
schedule_family <- function(hdr) {
  h <- as.character(hdr %||% "")
  if (length(h) != 1L || is.na(h) || !nzchar(h) || !(h %in% SCHEDULE_HEADER_NAMES))
    return(NA_character_)
  if (startsWith(h, "Wöchentlich") ||
      h %in% c("Montag und Donnerstag", "Montag", "Dienstag", "Mittwoch",
               "Donnerstag", "Freitag", "Samstag", "Sonntag")) return("weekly")
  if (startsWith(h, "14-tägig")) return("biweekly")
  if (startsWith(h, "Monatlich") || startsWith(h, "Am ersten")) return("monthly")
  if (h %in% c("Quartalsweise", "Alle 3 Monate oder alle 7500 Proben")) return("quarterly")
  NA_character_
}
# Fuer jeden Tag in `days` die faelligen Familien (sortiert wie die Labels).
# due_fn(header, date) -> TRUE/FALSE (in der App: is_header_due_on).
schedule_due_by_day <- function(headers, days, due_fn) {
  hs  <- unique(as.character(headers[nzchar(headers)]))
  fam <- vapply(hs, schedule_family, character(1), USE.NAMES = FALSE)
  hs  <- hs[!is.na(fam)]; fam <- fam[!is.na(fam)]
  lapply(seq_along(days), function(i) {
    hit <- vapply(hs, function(h) isTRUE(due_fn(h, days[i])), logical(1), USE.NAMES = FALSE)
    f <- unique(fam[hit])
    f[order(match(f, names(SCHEDULE_FAMILY_LABELS)))]
  })
}
# Hintergrund eines Kalendertags: eine Farbe, bei mehreren Familien Streifen.
calendar_cell_style <- function(fams) {
  if (!length(fams)) return("")
  cols <- unname(SCHEDULE_FAMILY_COLORS[fams])
  if (length(cols) == 1L) return(sprintf("background:%s;", cols))
  k <- length(cols)
  stops <- vapply(seq_len(k), function(i)
    sprintf("%s %d%% %d%%", cols[i], round(100 * (i - 1) / k), round(100 * i / k)), "")
  sprintf("background:linear-gradient(135deg,%s);", paste(stops, collapse = ","))
}

# ---- Ambulanz-Kontrollen am Wochenende automatisch "WE" (1.11.0) -----------
# Rueckmeldung Haematologie (g7/g15, 15.11.2026): die QC-Validierungen der
# Ambulanzen am XQ-320 (MVZ Del, Tag.Kli. Onko, Kikra) gibt es am Wochenende
# nie. Statt sie jedes Wochenende von Hand auf WE zu setzen, traegt die App
# fuer Samstag/Sonntag "WE" ein (nur leere Zellen, nie in die Zukunft, von
# "auto"). Steht im Aenderungsprotokoll; "Aendern" nimmt es wie jeden
# Eintrag zurueck.
AUTO_WEEKEND_TASKS <- list(
  g15 = "^(MVZ Del|Tag\\.Kli\\. Onko|Kikra Ambulanz) QC Validation"
)
AUTO_WEEKEND_WHO <- "auto"
auto_weekend_rows <- function(df, pattern) {
  if (is.null(df) || !nrow(df)) return(integer(0))
  hdr <- as.character(df$Header); hdr[is.na(hdr)] <- ""
  tsk <- trimws(as.character(df$Task)); tsk[is.na(tsk)] <- ""
  which(!nzchar(hdr) & grepl(pattern, tsk))
}
# Samstage/Sonntage in den letzten `back` Tagen bis einschliesslich heute.
auto_weekend_dates <- function(today = Sys.Date(), back = 6L) {
  d <- seq(as.Date(today) - back, as.Date(today), by = "day")
  d[as.integer(format(d, "%u")) >= 6L]
}
AUTO_WE_CACHE <- new.env(parent = emptyenv())
# Einmal pro Tag und Geraet (Cache im R-Prozess). Gibt die Anzahl neuer
# Eintraege zurueck.
auto_weekend_fill <- function(con, device_id, today = Sys.Date()) {
  pat <- AUTO_WEEKEND_TASKS[[device_id]]
  if (is.null(pat)) return(0L)
  key <- paste(device_id, today)
  if (isTRUE(AUTO_WE_CACHE[[key]])) return(0L)
  dates <- auto_weekend_dates(today)
  n <- 0L
  if (length(dates)) {
    df <- load_device_table(con, device_id)
    rows <- auto_weekend_rows(df, pat)
    for (d in as.list(dates)) for (r in rows) {
      dd <- as.integer(format(d, "%d")); mm <- as.integer(format(d, "%m"))
      yy <- as.integer(format(d, "%Y"))
      if (nzchar(trimws(read_cell_value(con, device_id, r, dd, mm, yy)))) next
      upsert_cell(con, device_id, r, dd, "WE", AUTO_WEEKEND_WHO, month = mm, year = yy)
      n <- n + 1L
    }
  }
  assign(key, TRUE, envir = AUTO_WE_CACHE)
  n
}

# ---- Aufgaben entfernen mit Historie (1.11.0) ----------------------------------
# Plant das Entfernen aller Aufgabenzeilen mit genau diesem Text. Eine Rubrik,
# unter der danach keine Aufgabe mehr steht, faellt mit weg. Ergebnis:
# list(df, drop = entfernte Zeilen, remap = alt -> neu fuer die uebrigen
# Zeilen) oder NULL, wenn es nichts zu tun gibt.
plan_task_removal <- function(df, task_text) {
  if (is.null(df) || !nrow(df)) return(NULL)
  hdr <- as.character(df$Header); hdr[is.na(hdr)] <- ""
  tsk <- trimws(as.character(df$Task)); tsk[is.na(tsk)] <- ""
  n <- nrow(df)
  drop <- which(!nzchar(hdr) & tsk == task_text)
  if (!length(drop)) return(NULL)
  hrows <- which(nzchar(hdr))
  for (h in hrows) {
    nxt <- hrows[hrows > h]
    end <- if (length(nxt)) nxt[1] - 1L else n
    blk <- if (end > h) (h + 1L):end else integer(0)
    tasks_in <- blk[nzchar(tsk[blk])]
    if (length(tasks_in) && all(tasks_in %in% drop)) drop <- c(drop, h, blk)
  }
  drop <- sort(unique(drop))
  keep <- setdiff(seq_len(n), drop)
  remap <- list()
  for (i in seq_along(keep)) if (keep[i] != i) remap[[as.character(keep[i])]] <- i
  out <- df[keep, , drop = FALSE]
  rownames(out) <- NULL
  list(df = out, drop = drop, remap = remap)
}

# CS 1 / CS 2 (11/2026): "Bestellung Verbrauchsmaterial" (Montag) und
# "Montags Bestellung" sind dieselbe Taetigkeit. Es bleibt eine Aufgabe:
# "Bestellung Verbrauchsmaterial" bei CS 1. Entfernt werden "Montags
# Bestellung" (CS 1) und die Bestellung bei CS 2 samt ihrer Historie; die
# uebrigen Haken/Bemerkungen ruecken mit (remap_row_indices).
CS_ORDER_REMOVE <- list(g6 = "Montags Bestellung", g16 = "Bestellung Verbrauchsmaterial")
migrate_cs_order <- function(con, device_id, df) {
  txt  <- CS_ORDER_REMOVE[[device_id]]
  if (is.null(txt)) return(df)
  plan <- plan_task_removal(df, txt)
  if (is.null(plan)) return(df)                          # already done
  ok <- tryCatch({
    for (tbl in c("task_status", "device_cell_status", "device_task_remark",
                  "device_task_remark_ack", "device_task_meta"))
      DBI::dbExecute(con, sprintf(
        "DELETE FROM %s WHERE device_id = $1 AND row_index = ANY($2::int[])", tbl),
        params = list(device_id, sprintf("{%s}", paste(plan$drop, collapse = ","))))
    remap_row_indices(con, device_id, plan$remap)
    TRUE
  }, error = function(e) {
    message("CS Bestellung: Migration fehlgeschlagen: ", conditionMessage(e)); FALSE })
  if (!ok) return(df)
  save_device_table(con, device_id, order_cols(plan$df), "<system>")
  try(audit_clear_task_cache(device_id), silent = TRUE)
  log_event(con, "plan.migration", entity_type = "geraet", entity_id = device_id,
            device_id = device_id, task_name = txt,
            old_value = sprintf("Zeilen %s", paste(plan$drop, collapse = ", ")),
            new_value = "entfernt",
            details = "Doppelte Montagsbestellung entfernt (bleibt: CS 1 Bestellung Verbrauchsmaterial)",
            who = "<system>")
  plan$df
}

# ---- Kalender: welche Aufgaben an einem Tag faellig sind (1.11.0) ----------
# Frage aus dem Labor (PFA, Cobas u411, Multiplate, MC1 auf einer Seite):
# woran sieht man, zu welchem Geraet eine Farbe gehoert? Je Aufgabenzeile:
# Zeitplan-Rubrik und Geraete-Rubrik darueber (z. B. "PFA (SN 00398)").
task_row_context <- function(hdrs, tasks) {
  hdrs <- as.character(hdrs); hdrs[is.na(hdrs)] <- ""
  tasks <- trimws(as.character(tasks)); tasks[is.na(tasks)] <- ""
  sched <- grp <- character(length(hdrs)); cs <- cg <- ""
  for (i in seq_along(hdrs)) {
    h <- trimws(hdrs[i])
    if (nzchar(h)) {
      if (h %in% SCHEDULE_HEADER_NAMES) cs <- h else { cg <- h; cs <- "" }
      next
    }
    sched[i] <- cs; grp[i] <- cg
  }
  keep <- nzchar(tasks) & nzchar(sched) &
    !is.na(vapply(sched, schedule_family, character(1), USE.NAMES = FALSE))
  data.frame(row = which(keep), task = tasks[keep], sched = sched[keep],
             group = sub("[[:space:]]*\\(SN[^)]*\\)", "", grp[keep]),
             stringsAsFactors = FALSE)
}
# Faellige Aufgaben an Tag d als Text, eine Zeile je Aufgabe.
due_task_lines <- function(ctx, d, due_fn) {
  if (!nrow(ctx)) return(character(0))
  hs  <- unique(ctx$sched)
  hit <- hs[vapply(hs, function(h) isTRUE(due_fn(h, d)), logical(1))]
  x <- ctx[ctx$sched %in% hit, , drop = FALSE]
  if (!nrow(x)) return(character(0))
  paste0("• ", ifelse(nzchar(x$group), paste0(x$group, ": "), ""), x$task)
}
due_groups_on <- function(ctx, d, due_fn) {
  if (!nrow(ctx)) return(character(0))
  hs  <- unique(ctx$sched)
  hit <- hs[vapply(hs, function(h) isTRUE(due_fn(h, d)), logical(1))]
  g <- unique(ctx$group[ctx$sched %in% hit]); g[nzchar(g)]
}

# ---- Kopf-Logo (1.10.0) ------------------------------------------------------
HUB_LOGO_DEFAULT <- "klinikum-logo.png"
# Pfad aus der DB, wenn die Datei in www/ existiert; sonst das Klinikum-Logo;
# NULL, wenn auch das fehlt.
hub_logo_src <- function(path, www_dir = "www") {
  p <- trimws(as.character(path %||% ""))
  if (length(p) == 1L && !is.na(p) && nzchar(p) && !identical(p, "hub-header.png") &&
      file.exists(file.path(www_dir, p))) return(p)
  if (file.exists(file.path(www_dir, HUB_LOGO_DEFAULT))) HUB_LOGO_DEFAULT else NULL
}

# ---- "Alle erledigt" fuer zusammengehoerige Wartungsbloecke (1.10.0) -------
# Rueckmeldung COBAS Pro: die 14 Aufgaben der Wochenwartung am Mittwoch werden
# zusammen gemacht und sollen mit einem Klick abgehakt werden koennen. Jede
# Aufgabe bekommt trotzdem ihren eigenen Haken (Monatsuebersicht, PDF und
# Faelligkeiten bleiben pro Aufgabe), einzelne lassen sich danach mit
# "Aendern" zuruecknehmen. Nur fuer die hier genannten Geraete/Rubriken.
# Einzelne Aufgaben bleiben wie bisher einzeln abhakbar.
BULK_DONE_SECTIONS <- list(
  g4  = "Wöchentlich (Mittwoch, TD)",   # COBAS Pro I  (14 Aufgaben)
  g5  = "Wöchentlich (Mittwoch, TD)",   # COBAS Pro II (14 Aufgaben)
  g6  = "Wöchentlich (Mittwoch)",       # CS 1 Wochenwartung
  g16 = "Wöchentlich (Donnerstag)"      # CS 2 Wochenwartung
)
bulk_done_allowed <- function(device_id, hdr) {
  d <- as.character(device_id %||% "")
  length(d) == 1L && !is.na(d) && d %in% names(BULK_DONE_SECTIONS) &&
    trimws(as.character(hdr %||% ""))[1] %in% BULK_DONE_SECTIONS[[d]]
}
# Aufgabenzeilen unter der Rubrik in Zeile hdr_row (bis zur naechsten Rubrik).
section_task_rows <- function(df, hdr_row) {
  hdr <- as.character(df$Header); hdr[is.na(hdr)] <- ""
  tsk <- as.character(df$Task);   tsk[is.na(tsk)] <- ""
  n <- nrow(df)
  if (is.na(hdr_row) || hdr_row < 1L || hdr_row >= n || !nzchar(hdr[hdr_row])) return(integer(0))
  nxt <- which(nzchar(hdr) & seq_len(n) > hdr_row)
  end <- if (length(nxt)) nxt[1] - 1L else n
  if (end <= hdr_row) return(integer(0))
  rr <- (hdr_row + 1L):end
  rr[nzchar(trimws(tsk[rr]))]
}

# ---- Nachtraege im Tab "Ueberfaellige Aufgaben" (1.10.0) ----------------------
# Rueckmeldung COBAS Pro I (11/2026): Messzellreinigung und ISE-Schlauchsystem
# wurden am 11.11. im Tab "Ueberfaellige Aufgaben" abgehakt, der Haken stand
# aber beim Faelligkeitstag 04.11. -- als waere die Wartung puenktlich gewesen.
# Der Haken bleibt beim Faelligkeitstag (der versaeumte Termin gilt damit als
# erledigt, die naechsten Termine bleiben richtig), die Bemerkung bekommt aber
# automatisch "Nachgeholt am <Datum>" (bei einem Grund wie D/NE: "Nachgetragen
# am <Datum>"). Sichtbar in der Monatsuebersicht (Stift) und im PDF.
LATE_NOTE_RE <- "^(Nachgeholt|Nachgetragen) am [0-9]{2}[.][0-9]{2}[.][0-9]{4}"
# text   = was die Person eingegeben hat; stored = bereits gespeicherte
# Bemerkung (ein vorhandener Vermerk behaelt sein Datum).
late_entry_note <- function(text, due, entered = Sys.Date(), done = TRUE, stored = "") {
  txt <- trimws(as.character(text %||% ""))
  due <- as.Date(due); entered <- as.Date(entered)
  if (is.na(due) || is.na(entered) || entered <= due) return(txt)
  if (grepl(LATE_NOTE_RE, txt)) return(txt)
  st   <- trimws(as.character(stored %||% ""))
  note <- regmatches(st, regexpr(LATE_NOTE_RE, st))
  if (!length(note))
    note <- sprintf("%s am %s", if (isTRUE(done)) "Nachgeholt" else "Nachgetragen",
                    format(entered, "%d.%m.%Y"))
  if (nzchar(txt)) paste0(note, " – ", txt) else note
}
strip_late_note <- function(text)
  trimws(sub(paste0(LATE_NOTE_RE, "( – )?"), "", trimws(as.character(text %||% ""))))

# ---- Handsontable renderer (per-cell locking) ----
cells_readonly_for_headers <- function(df, current_user_initials, cell_status_df,
                                       role = "user", invalid_days = integer(),
                                       month = as.integer(format(Sys.Date(), "%m")),
                                       year  = as.integer(format(Sys.Date(), "%Y")),
                                       read_only_all = FALSE,
                                       remarks_df = NULL,
                                       due_cells = NULL) {
  df_show <- overlay_for_render(df, cell_status_df)
  
  # ---- Space-saving display merge: Header + Aufgabe -> single column --------
  # To reclaim horizontal width (so more day columns fit without scrolling),
  # the grid DISPLAYS one merged "Aufgabe" column: header rows show the
  # schedule header text, task rows show the task text. This is purely a
  # render-time transform -- the underlying df (Header, Task, 1..31) is
  # untouched, so all due-date logic, history alignment, save paths, admin
  # tools and the PDF export keep working exactly as before.
  #
  # df_show      : original 2-column structure -> drives all locking/coloring
  #                logic below (header_rows via df_show$Header, etc.)
  # df_render    : what rhandsontable actually shows -> merged single column
  #                + day columns. Column indices for hot_cell() must be taken
  #                relative to df_render, so day-column names are identical
  #                and a "Merge" column replaces the Header+Task pair.
  is_header_row <- nzchar(df_show$Header)
  merged_label  <- ifelse(is_header_row, df_show$Header, df_show$Task)
  day_cols      <- intersect(as.character(1:31), names(df_show))
  df_render <- data.frame(Aufgabe = merged_label, stringsAsFactors = FALSE,
                          check.names = FALSE)
  for (d in day_cols) df_render[[d]] <- df_show[[d]]
  
  # Build a per-cell tooltip map (row_col -> "von X · timestamp [+ Bemerkung]")
  # so the who/when info shows as a native cell hover-title anchored EXACTLY
  # to the day cell that holds the checkmark -- keeping the mark and its
  # attribution together in one cell, instead of the detached comment popup
  # that could drift to the top of the table. Keyed by 0-based row and the
  # day-column NAME, matched in the renderer via instance.getColHeader / prop.
  cell_tooltip <- list()
  if (!missing(cell_status_df) && !is.null(cell_status_df) && nrow(cell_status_df)) {
    # Format all timestamps in ONE call. Formatting them one by one (with a
    # timezone lookup each time) took ~80% of the grid build time -- about
    # a second for a full month of entries, on every re-render.
    when_all <- tryCatch(
      format(as.POSIXct(cell_status_df$updated_at, tz = "Europe/Berlin"),
             "%Y-%m-%d %H:%M %Z"),
      error = function(e) rep("", nrow(cell_status_df)))
    when_all[is.na(when_all)] <- ""
    for (i in seq_len(nrow(cell_status_df))) {
      rr <- cell_status_df$row_index[i]
      dd <- as.character(cell_status_df$day[i])
      who <- cell_status_df$updated_by[i] %||% ""
      if (rr < 1 || rr > nrow(df_render)) next
      if (!(dd %in% day_cols)) next
      cell_tooltip[[paste0(rr - 1, "_", dd)]] <- sprintf("von %s \u00b7 %s", who, when_all[i])
    }
  }
  
  # German-friendly column headers:
  #   merged "Aufgabe" column -> "Aufgabe"
  #   day columns 1..31 -> day number with the weekday BELOW it (as in the
  #   PDF report), using the selected month/year. Weekends are highlighted.
  if (length(month) != 1L || is.na(month)) month <- as.integer(format(Sys.Date(), "%m"))
  if (length(year)  != 1L || is.na(year))  year  <- as.integer(format(Sys.Date(), "%Y"))
  display_names <- names(df_render)
  display_names[display_names == "Aufgabe"] <- "Aufgabe"
  de_wd <- c("So", "Mo", "Di", "Mi", "Do", "Fr", "Sa")
  weekend_days <- character(0)   # day columns shaded like in the PDF
  for (d in 1:31) {
    key <- as.character(d)
    idx <- which(display_names == key)
    if (!length(idx)) next
    dt <- tryCatch(
      suppressWarnings(as.Date(sprintf("%04d-%02d-%02d", year, month, d))),
      error = function(e) as.Date(NA_character_)
    )
    if (length(dt) != 1L || is.na(dt) || as.integer(format(dt, "%d")) != d) {
      display_names[idx] <- key
    } else {
      wd <- as.POSIXlt(dt)$wday + 1L
      is_we <- wd %in% c(1L, 7L)   # So / Sa
      if (is_we) weekend_days <- c(weekend_days, key)
      display_names[idx] <- sprintf(
        "%d<br><span style=\"font-size:10px; font-weight:normal; color:%s;\">%s</span>",
        d, if (is_we) "#c62828" else "#6c757d", de_wd[wd])
    }
  }
  
  # Rueckmeldung aus dem Labor: beim Scrollen waren weder die Aufgabenspalte
  # noch die Tagesueberschriften noch sichtbar. Zwei Massnahmen:
  #  1) `height` -- damit scrollt Handsontable in seinem eigenen Viewport.
  #     Nur dann bleibt die Kopfzeile mit den Tagen oben haften. Ohne Hoehe
  #     rendert das Widget in voller Laenge und der aeussere Container
  #     scrollt, wodurch die Kopfzeile mit nach oben wegwandert.
  #  2) `fixedColumnsLeft = 1` -- friert die Spalte "Aufgabe" links ein, so
  #     dass beim horizontalen Scrollen ueber 31 Tage immer sichtbar bleibt,
  #     zu welcher Aufgabe eine Zelle gehoert.
  # Rubrikzeilen werden NICHT mehr ueber ihren Text erkannt. Frueher glich der
  # Renderer den Zellwert gegen eine fest verdrahtete Liste von Zeitplan-Namen
  # ab; jede Rubrik, die dort fehlte (z. B. Arbeitstaeglich, PFA (SN 00398),
  # O neg-Konserven ...), blieb deshalb weiss und war nicht als Rubrik
  # erkennbar. Jetzt liefert R die Zeilennummern direkt -- damit ist jede
  # Rubrik eingefaerbt, egal wie sie heisst.
  # Zusaetzlich: Zeilen, deren Text exakt ein Zeitplan-Name ist (z. B.
  # "Montag und Donnerstag"), die aber in der Spalte Aufgabe statt Header
  # gespeichert sind -- im Plan sind das Rubriken, also gleiche Hervorhebung.
  # Nur Anzeige; die gespeicherten Daten bleiben unveraendert.
  HEADER_ROW_BLUE   <- "#003b73"
  looks_like_header <- is_header_row |
    trimws(as.character(df_show$Task)) %in% SCHEDULE_HEADER_NAMES
  header_rows_json  <- jsonlite::toJSON(as.integer(which(looks_like_header) - 1L))
  # 1.10.0: Rubrikzeilen in der Farbe ihrer Familie (wie Tagesliste und
  # Kalender): woechentlich blau, 14-taegig indigo, monatlich lila,
  # quartalsweise braun; alle anderen Rubriken Markenblau.
  hdr_idx <- which(looks_like_header)
  header_colors <- setNames(as.list(vapply(hdr_idx, function(i)
    schedule_header_color(merged_label[i], HEADER_ROW_BLUE), character(1))),
    as.character(hdr_idx - 1L))
  header_colors_json <- if (length(header_colors))
    jsonlite::toJSON(header_colors, auto_unbox = TRUE) else "{}"

  # columnHeaderHeight: Platz fuer die zweizeilige Tageskopfzeile.
  # colWidths: Aufgabe 240 px, alle Tage gleich breit (vorher je nach Inhalt
  # unterschiedlich). stretchH verteilt Restbreite gleichmaessig.
  # Eine Zeile pro Aufgabe (wordWrap aus): umbrochene Texte in der
  # eingefrorenen Spalte Aufgabe machten die Zeile links hoeher als rechts,
  # dadurch waren Aufgaben und Tage gegeneinander verschoben. Langer Text
  # wird abgeschnitten, der volle Text steht im Hover-Hinweis.
  rh <- rhandsontable(df_render, stretchH = "none",
                      fixedColumnsLeft = 1, height = 600,
                      columnHeaderHeight = 38,
                      wordWrap = FALSE,
                      colWidths = c(340, rep(38, length(day_cols)))) %>%
    # Zusammengefuehrte Spalte Aufgabe: Rubrikzeilen bekommen einen
    # einheitlichen blauen Balken in der Markenfarbe, Aufgabenzeilen bleiben
    # schlicht und leicht eingerueckt, damit sie sichtbar unter ihrer Rubrik
    # haengen. Sortierung ist fuer diese Spalte aus -- Sortieren wuerde die
    # Zuordnung Rubrik -> Aufgaben zerreissen.
    hot_col(
      "Aufgabe",
      readOnly = TRUE,
      renderer = htmlwidgets::JS(sprintf("
        function (instance, td, row, col, prop, value, cellProperties) {
          Handsontable.renderers.TextRenderer.apply(this, arguments);
          var headerRows = %s;
          var hdrCol = %s;
          var isHeader = headerRows.indexOf(row) !== -1;
          td.title = value == null ? '' : String(value);
          td.style.whiteSpace = 'nowrap';
          td.style.overflow = 'hidden';
          td.style.textOverflow = 'ellipsis';
          if (isHeader) {
            td.style.background = hdrCol[String(row)] || '%s';
            td.style.color = '#ffffff';
            td.style.fontWeight = 'bold';
            td.style.paddingLeft = '6px';
          } else {
            td.style.background = '#ffffff';
            td.style.color = '#212529';
            td.style.fontWeight = 'normal';
            td.style.paddingLeft = '18px';
          }
        }
      ", header_rows_json, header_colors_json, HEADER_ROW_BLUE))
    ) %>%
    hot_cols(columnSorting = FALSE, manualColumnResize = TRUE) %>%
    # Nur Anzeige (1.10.0): Eingaben/Einfuegen in der Tabelle wurden nie
    # gespeichert und waren nach dem Abmelden weg. Eingetragen wird in
    # "Taegliche Aufgaben" / "Ueberfaellige Aufgaben". read_only_all bleibt
    # als Parameter fuer Aufrufer erhalten.
    hot_table(highlightCol = TRUE, highlightRow = TRUE, rowHeaders = FALSE, comments = TRUE,
              readOnly = TRUE)
  
  # Attach native hover-title tooltips (who/when) to the day cells, anchored
  # exactly to each cell so the checkmark and its attribution stay together.
  tooltip_json <- if (length(cell_tooltip)) {
    jsonlite::toJSON(cell_tooltip, auto_unbox = TRUE)
  } else {
    "{}"   # empty object (not []) so hasOwnProperty is always safe
  }
  
  # Bemerkungen sichtbar machen (Rueckmeldung aus dem Labor: ein Kommentar
  # zu "erledigt" oder "nicht erledigt" soll auch in der Monatsuebersicht
  # erscheinen). Jede Zelle mit Bemerkung bekommt ein blaues Stift-Symbol,
  # der Text steht im Hover-Hinweis (zusammen mit wer/wann). Ersetzt die
  # frueheren Kommentar-Boxen (rotes Eck), die man leicht uebersehen hat.
  remark_tips <- list()
  if (!is.null(remarks_df) && is.data.frame(remarks_df) && nrow(remarks_df)) {
    for (i in seq_len(nrow(remarks_df))) {
      rr <- suppressWarnings(as.integer(remarks_df$row_index[i]))
      dd <- as.character(suppressWarnings(as.integer(remarks_df$day[i])))
      if (is.na(rr) || rr < 1 || rr > nrow(df_show) || !(dd %in% day_cols)) next
      if (nzchar(df_show$Header[rr])) next
      txt <- trimws(as.character(remarks_df$remark_text[i] %||% ""))
      opt <- trimws(as.character(remarks_df$option_code[i] %||% ""))
      if (is.na(txt)) txt <- ""
      if (is.na(opt)) opt <- ""
      if (!nzchar(txt) && !nzchar(opt)) next
      who <- as.character(remarks_df$updated_by[i] %||% "")
      if (is.na(who)) who <- ""
      label <- trimws(paste(if (nzchar(opt)) sprintf("[%s]", opt) else "", txt))
      remark_tips[[paste0(rr - 1L, "_", dd)]] <-
        if (nzchar(who)) sprintf("Bemerkung von %s: %s", who, label)
        else sprintf("Bemerkung: %s", label)
    }
  }
  remark_json <- if (length(remark_tips)) {
    jsonlite::toJSON(remark_tips, auto_unbox = TRUE)
  } else "{}"
  
  day_renderer <- htmlwidgets::JS(sprintf("
    function (instance, td, row, col, prop, value, cellProperties) {
      Handsontable.renderers.TextRenderer.apply(this, arguments);
      var tips = %s;
      var weekend = %s;
      var hdrRows = %s;
      var rem = %s;
      var due = %s;
      var hdrCol = %s;
      var tint = %s;
      var famDark = %s;
      var famLabel = %s;
      var key = row + '_' + prop;   // prop is the column name (the day number)
      td.title = '';
      td.style.cursor = '';
      if (hdrRows.indexOf(row) !== -1) {
        // Rubrikzeile: ganze Zeile in der Familienfarbe hinterlegen
        td.style.background = hdrCol[String(row)] || '%s';
        td.style.textAlign = 'center';
        return;
      }
      if (tips && tips.hasOwnProperty(key)) {
        td.title = tips[key];
        td.style.cursor = 'help';
      }
      if (rem && rem.hasOwnProperty(key)) {
        // Bemerkung: blaues Stift-Symbol + Text im Hover-Hinweis
        td.title = (td.title ? td.title + '\\n' : '') + rem[key];
        td.style.cursor = 'help';
        var m = document.createElement('span');
        m.textContent = ' \u270e';
        m.style.color = '#1565c0';
        m.style.fontWeight = '700';
        td.appendChild(m);
      }
      // Wochenendspalten leicht hinterlegen (wie im PDF)
      td.style.background = (weekend.indexOf(String(prop)) !== -1) ? '%s' : '';
      td.style.boxShadow = '';
      // Faelligkeit: Familienfarbe hell = an diesem Tag faellig,
      // gruen = erledigt (Ampel: gruen nur fuer erledigt)
      if (due && due.hasOwnProperty(key)) {
        var st = due[key];
        td.style.background = st === 'done' ? '%s' : (tint[st] || '#eceff1');
        // Balken unten in der Rubrikfarbe: faellige Tage auch auf hellen
        // Bildschirmen / im Labor gut erkennbar
        td.style.boxShadow = 'inset 0 -3px 0 ' + (st === 'done' ? '#2e7d32' : (famDark[st] || '#90a4ae'));
        if (!td.title) td.title = st === 'done' ? 'Fällig – erledigt'
          : ((famLabel[st] ? famLabel[st] + ' – ' : '') + 'an diesem Tag fällig');
      }
      td.style.textAlign = 'center';
    }
  ", tooltip_json, jsonlite::toJSON(weekend_days), header_rows_json, remark_json,
     if (length(due_cells)) jsonlite::toJSON(due_cells, auto_unbox = TRUE) else "{}",
     header_colors_json,
     jsonlite::toJSON(as.list(SCHEDULE_FAMILY_TINT), auto_unbox = TRUE),
     jsonlite::toJSON(as.list(SCHEDULE_FAMILY_DARK), auto_unbox = TRUE),
     jsonlite::toJSON(as.list(SCHEDULE_FAMILY_LABELS), auto_unbox = TRUE),
     HEADER_ROW_BLUE, WEEKEND_CELL_GREY, DONE_CELL_GREEN))
  for (d in day_cols) {
    rh <- rh %>% hot_col(d, renderer = day_renderer)
  }
  
  
  # ---- Per-cell settings (read-only locks + comment boxes) ----------------
  # Collected in one lookup and handed to Handsontable in a single step at
  # the end. Previously every lock/comment was a separate hot_cell() call;
  # each call copies the whole settings list, so with ~31 locks per header
  # row plus every entry the grid took 0.3-0.6 s to build -- on every
  # re-render, i.e. after every tick. Also, rhandsontable >= 0.3.8 treats
  # hot_cell()'s row as 1-based and subtracts 1 itself, while this code
  # passed an already 0-based row -> locks and Bemerkungs-Kommentare landed
  # one row too high. Here row/col are written directly as 0-based indices,
  # which is what Handsontable expects, independent of the package version.
  cell_cfg <- new.env(hash = TRUE, parent = emptyenv())
  day_col0 <- setNames(match(names(df_render), names(df_render)) - 1L, names(df_render))
  set_cell <- function(r, d, readOnly = NULL, comment = NULL) {
    d <- as.character(d)
    if (is.na(day_col0[d])) return(invisible(NULL))
    k <- paste0(r, "_", d)
    cur <- if (exists(k, envir = cell_cfg, inherits = FALSE))
      get(k, envir = cell_cfg, inherits = FALSE)
    else list(row = as.integer(r) - 1L, col = unname(day_col0[d]))
    if (!is.null(readOnly)) cur$readOnly <- readOnly
    if (!is.null(comment)) {
      prev <- cur$comment$value %||% ""
      cur$comment <- list(value = if (nzchar(prev)) paste(prev, comment, sep = "\n") else comment)
    }
    assign(k, cur, envir = cell_cfg)
    invisible(NULL)
  }
  
  # Header ROWS: day cells are read-only (no data entry there)
  header_rows <- which(df_show$Header != "")
  for (r in header_rows) for (d in day_cols) set_cell(r, d, readOnly = TRUE)
  
  # lock invalid days
  if (length(invalid_days)) {
    for (d in as.character(invalid_days)) {
      if (d %in% day_cols) {
        for (r in seq_len(nrow(df_show))) {
          set_cell(r, d, readOnly = TRUE, comment = "Ungültig für diesen Monat")
        }
      }
    }
  }
  
  # per-cell locks
  if (!missing(cell_status_df) && nrow(cell_status_df)) {
    for (i in seq_len(nrow(cell_status_df))) {
      rr  <- cell_status_df$row_index[i]
      dd  <- as.character(cell_status_df$day[i])
      who <- cell_status_df$updated_by[i]
      if (!(dd %in% names(df_show))) next
      if (rr < 1 || rr > nrow(df_show)) next
      if (df_show$Header[rr] != "") next
      if (!identical(who, current_user_initials) && role != "admin") {
        set_cell(rr, dd, readOnly = TRUE)
      }
      # who/when and any Bemerkung are shown as the cell's hover text and
      # a marker (see cell_tooltip / remark_tips above).
    }
  }
  
  cell_list <- unname(mget(ls(cell_cfg), envir = cell_cfg))
  if (length(cell_list)) {
    rh$x$cell <- c(rh$x$cell, cell_list)
    if (any(vapply(cell_list, function(x) !is.null(x$comment), logical(1))))
      rh <- rh %>% hot_table(enableComments = TRUE)
  }
  
  # Tageszahl + Wochentag als Spaltenkopf setzen. Bewusst erst ganz am Ende:
  # hot_col()/hot_cell() suchen Spalten ueber ihren Kopf ("1".."31") -- mit
  # den neuen Koepfen wuerden sie nichts mehr finden. Frueher wurde
  # colHeaders an hot_cols() uebergeben; das reicht den Wert aber nur an die
  # einzelnen Spalten weiter, wo Handsontable ihn ignoriert -- deshalb waren
  # die Wochentage nie zu sehen.
  rh$x$colHeaders <- display_names
  # Kein Kontextmenue (Zeilen einfuegen/loeschen) -- Tabelle ist nur Anzeige.
  # Erst hier gesetzt: hot_table(enableComments=) baut sonst ein Menue.
  rh$x$contextMenu <- FALSE

  rh
}


# Overlay helper used above
overlay_for_render <- function(df, cell_status_df) {
  out <- df
  if (!nrow(cell_status_df)) return(order_cols(out))
  for (i in seq_len(nrow(cell_status_df))) {
    rr <- cell_status_df$row_index[i]
    dd <- as.character(cell_status_df$day[i])
    if (rr >= 1 && rr <= nrow(out) && dd %in% names(out) && out$Header[rr] == "") {
      out[rr, dd] <- cell_status_df$value_text[i]
    }
  }
  order_cols(out)
}
