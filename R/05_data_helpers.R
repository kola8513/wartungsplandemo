# =============================================================================
# 05_data_helpers.R
# Task/option helpers, device table + cell + remark persistence, audit log, replacement-date logic.
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# =============================================================================

# ---- Utilities ----
`%||%` <- function(a, b) if (is.null(a) || length(a) == 0 || (length(a) == 1 && is.na(a))) b else a

# Umlaute fuer Dateinamen (Downloads), z. B. "Hämatologie" -> "Haematologie".
UMLAUT_ASCII <- c("ä" = "ae", "ö" = "oe", "ü" = "ue", "Ä" = "Ae",
                  "Ö" = "Oe", "Ü" = "Ue", "ß" = "ss")

order_cols <- function(df) {
  day_cols <- intersect(as.character(1:31), names(df))
  front    <- intersect(c("Header", "Task", "Done", "Kommentar", "Benutzer"), names(df))
  other    <- setdiff(names(df), c(front, day_cols))
  df[, c(front, day_cols, other), drop = FALSE]
}

# Define task option tokens globally so all server functions can use them
TASK_OPTIONS <- c("WE (Wochenende)", "FT (Feiertag)", "Ø (An diesem Tag wurden keine Analysen gestartet)", 
                  "W.e. (Wartungspunkt ist in einer größeren Wartung enthalten)", "ne (Nicht erforderlich (für die Rubrik „ bei Bedarf“))", 
                  "D (Gerät / Modul defekt)", "NE (Nicht erledigt – bitte Bemerkung eintragen)",
                  "sB (Siehe Bemerkungen)", "sQ (Siehe Quasi)")

# Task-row flow helpers (Rueckmeldung: Ablauf erledigt / nicht erledigt war
# unklar). The reason dropdown only appears after "Nicht erledigt" and starts
# with an explicit prompt; the comment field's placeholder depends on the
# state, so users see whether they comment the completion or the reason.
TASK_REASON_PROMPT <- "Bitte auswählen, warum die Aufgabe nicht erledigt ist ..."
task_reason_choices <- function() c(setNames("", TASK_REASON_PROMPT), TASK_OPTIONS)
task_state_class <- function(is_done, selected_opt) {
  if (isTRUE(is_done)) "state-done"
  else if (nzchar(selected_opt %||% "")) "state-notdone"
  else "state-open"
}
task_remark_placeholder <- function(state) {
  switch(state,
         "state-done"    = "Kommentar zur Erledigung (optional) ...",
         "state-notdone" = "Bemerkung zum Grund (bei NE bitte ausfüllen) ...",
         "Bemerkung ...")
}

# Abbreviation code -> full German meaning (word form). Single source of
# truth used by the checklist legend and by any place that shows an option
# code, so users see e.g. "Nicht erledigt" instead of just "NE".
OPTION_MEANINGS <- c(
  "WE"   = "Wochenende",
  "FT"   = "Feiertag",
  "Ø"    = "An diesem Tag wurden keine Analysen gestartet",
  "W.e." = "Wartungspunkt ist in einer größeren Wartung enthalten",
  "ne"   = "Nicht erforderlich (für die Rubrik „bei Bedarf“)",
  "D"    = "Gerät / Modul defekt",
  "NE"   = "Nicht erledigt",
  "sB"   = "Siehe Bemerkungen",
  "sQ"   = "Siehe Quasi"
)

# Given a stored option code (e.g. "NE", "WE"), return "NE – Nicht erledigt".
# Falls back to the raw code if unknown.
option_full_label <- function(code) {
  code <- trimws(as.character(code %||% ""))
  if (!nzchar(code)) return("")
  # [[ ]] on a missing name errors ("subscript out of bounds"); unknown codes
  # (e.g. "Tech") are shown as they are.
  meaning <- if (code %in% names(OPTION_MEANINGS)) OPTION_MEANINGS[[code]] else NA
  if (is.null(meaning) || is.na(meaning)) code else paste0(code, " \u2013 ", meaning)
}


# ---- Base grid JSON (load/save) ----
# ---- Moving a task row to another schedule section ------------------------
# Used by the admin tool "Aufgabe bearbeiten" and by one-time migrations in
# load_device_table().
# Renumbering row positions is the tricky part here: task_status,
# device_cell_status, device_task_remark, and device_task_meta all key
# their historical entries by plain positional row_index. Moving a task
# into a different schedule section means physically relocating its row,
# which shifts the position of every row between the old and new spot --
# if we didn't also renumber THEIR history, checkmarks/remarks would end
# up silently attached to the wrong task. remap_row_indices() keeps all
# four tables in sync whenever a move happens.

# Compute the full old-index -> new-index mapping for a move of row
# `p_old` (out of `n` original rows) to new position `q` (1-based, in the
# table that already had `p_old` removed). Returns a named list, old
# index (as character) -> new index; only rows that actually move are
# included.
compute_move_remap <- function(n, p_old, q) {
  remap <- list()
  for (k in seq_len(n)) {
    if (k == p_old) next
    m  <- if (k < p_old) k else k - 1L
    fp <- if (m < q) m else m + 1L
    if (fp != k) remap[[as.character(k)]] <- fp
  }
  remap
}

# Apply a row_index remap to every history table for one device. Uses a
# negative holding range in a first pass so no intermediate UPDATE can
# collide with another row's primary key, regardless of the shift pattern.
remap_row_indices <- function(con, device_id, remap) {
  if (!length(remap)) return(invisible(NULL))
  tables <- c("task_status", "device_cell_status", "device_task_remark",
              "device_task_remark_ack", "device_task_meta")
  OFFSET <- 1000000L
  DBI::dbWithTransaction(con, {
    for (tbl in tables) {
      for (old_idx in as.integer(names(remap))) {
        DBI::dbExecute(con, sprintf(
          "UPDATE %s SET row_index = $1 WHERE device_id = $2 AND row_index = $3", tbl),
          params = list(-(old_idx + OFFSET), device_id, old_idx))
      }
      for (old_idx in as.integer(names(remap))) {
        new_idx <- remap[[as.character(old_idx)]]
        DBI::dbExecute(con, sprintf(
          "UPDATE %s SET row_index = $1 WHERE device_id = $2 AND row_index = $3", tbl),
          params = list(new_idx, device_id, -(old_idx + OFFSET)))
      }
    }
  })
}

# Move task row `row_idx` (Header == "") so it becomes the last task under
# `new_header`'s block. If that schedule doesn't exist yet on this
# device, a new header block for it is appended at the end first. Returns
# list(df = <new table>, remap = <old->new row_index map, incl. the
# moved row itself>) so the caller can keep history tables in sync.
move_task_to_header <- function(df, row_idx, new_header) {
  n <- nrow(df)
  if (is.null(df) || row_idx < 1 || row_idx > n || nzchar(df$Header[row_idx]))
    return(list(df = df, remap = list()))
  row <- df[row_idx, , drop = FALSE]
  df_without <- df[-row_idx, , drop = FALSE]
  hdr_idx <- which(df_without$Header == new_header)
  if (!length(hdr_idx)) {
    new_hdr_row <- df_without[1, , drop = FALSE]
    new_hdr_row[1, ] <- ""
    new_hdr_row$Header <- new_header
    df_without <- rbind(df_without, new_hdr_row)
    hdr_idx <- nrow(df_without)
  }
  hi <- tail(hdr_idx, 1)
  later <- which(nzchar(df_without$Header))
  later <- later[later > hi]
  end_idx <- if (length(later)) min(later) - 1L else nrow(df_without)
  q <- end_idx + 1L
  before <- df_without[seq_len(end_idx), , drop = FALSE]
  after  <- if (end_idx < nrow(df_without)) df_without[(end_idx + 1L):nrow(df_without), , drop = FALSE] else df_without[0, , drop = FALSE]
  df_new <- rbind(before, row, after)
  
  remap <- compute_move_remap(n, row_idx, q)
  if (q != row_idx) remap[[as.character(row_idx)]] <- q
  
  list(df = df_new, remap = remap)
}


# ---- CS1 (g6): Fotometerlampe nach "Bei Bedarf" --------------------------------
# Rueckmeldung aus dem Labor: die Lampe wird nach Betriebsstunden gewechselt
# (alle 1000 Std. / ca. 5 Wochen), nicht monatlich -- wie bei CS2 unter
# "Bei Bedarf" mit Kalenderfeld (LAMP_DEVICES). Die Zeile wird einmalig aus
# "Monatlich" ans Ende von "Bei Bedarf" verschoben; Haken und Bemerkungen
# wandern mit (remap_row_indices). Returns the possibly changed table.
CS1_LAMP_TASK <- "Fotometerlampe kalibrieren/wechseln & Alle 1000 Std. (ca. 5 Wochen)"
migrate_cs1_lamp <- function(con, df) {
  hdr <- as.character(df$Header); tsk <- as.character(df$Task)
  hit <- which(!nzchar(hdr) & grepl("fotometerlampe", tolower(tsk)))
  if (length(hit) != 1L || !any(hdr == "Bei Bedarf")) return(df)
  r <- hit[1L]
  sec <- { h <- hdr[seq_len(r)]; h <- h[nzchar(h)]; if (length(h)) tail(h, 1) else "" }
  if (identical(sec, "Bei Bedarf")) return(df)          # already done
  moved <- move_task_to_header(df, r, "Bei Bedarf")
  q <- moved$remap[[as.character(r)]] %||% r
  moved$df$Task[q] <- CS1_LAMP_TASK
  ok <- tryCatch({ remap_row_indices(con, "g6", moved$remap); TRUE },
                 error = function(e) {
                   message("CS1 Lampe: row_index-Remap fehlgeschlagen: ", conditionMessage(e))
                   FALSE })
  if (!ok) return(df)                                    # keep history consistent
  save_device_table(con, "g6", order_cols(moved$df), "<system>")
  try(audit_clear_task_cache("g6"), silent = TRUE)
  log_event(con, "plan.migration", entity_type = "geraet", entity_id = "g6",
            device_id = "g6", task_name = CS1_LAMP_TASK,
            old_value = sprintf("Zeile %d (%s)", r, sec),
            new_value = sprintf("Zeile %d (Bei Bedarf)", q),
            details = "Fotometerlampe von Monatlich nach Bei Bedarf verschoben (Kalenderfeld wie CS2)",
            who = "<system>")
  moved$df
}

load_device_table <- function(con, device_id) {
  # Try to read stored JSON grid
  res <- DBI::dbGetQuery(
    con,
    "SELECT data_json FROM device_tables WHERE device_id = $1",
    params = list(device_id)
  )
  if (nrow(res) == 0) {
    # no saved table -> special-case g1: create & return template; otherwise return NULL
    if (identical(device_id, "g1")) {
      df_template <- create_initial_table("g1")
      # persist template so future loads pick it up
      save_device_table(con, "g1", df_template, "<system>")
      return(df_template)
    }
    return(NULL)
  }
  df <- as.data.frame(jsonlite::fromJSON(res$data_json[[1]]),
                      stringsAsFactors = FALSE, check.names = FALSE)
  bad <- intersect(c("Done", "Kommentar", "Benutzer"), names(df))
  if (length(bad)) df <- df[, setdiff(names(df), bad), drop = FALSE]
  
  # Ensure the g1 table is up-to-date with the current template.
  # GUARD: only attempt structural migration when the stored row count
  # differs from the template's. Once the structure matches, this block is
  # skipped entirely on every future load -- so it can never re-shuffle rows
  # underneath existing checkmark history (which is keyed by row position).
  if (identical(device_id, "g1") && nrow(df) != nrow(create_initial_table("g1"))) {
    df_template <- create_initial_table("g1")
    n_existing  <- nrow(df)
    n_template  <- nrow(df_template)
    needs_save  <- FALSE
    df_before   <- df   # to skip the DB write when nothing actually changed
    
    # Only inject task texts when NO data row has any task text yet (first-time migration)
    data_rows     <- which(df$Header == "")
    has_task_text <- length(data_rows) > 0 && any(nzchar(df$Task[data_rows]))
    if (!has_task_text) {
      n_min <- min(n_existing, n_template)
      for (i in seq_len(n_min)) {
        if (df$Header[i] == "" && nzchar(df_template$Task[i]) && !nzchar(df$Task[i])) {
          df$Task[i] <- df_template$Task[i]
          needs_save <- TRUE
        }
      }
    }
    
    # Replace PFA section with new template structure
    pfa_idx_stored <- which(df$Header == "PFA (SN 00398)")
    pfa_idx_template <- which(df_template$Header == "PFA (SN 00398)")
    if (length(pfa_idx_stored) > 0 && length(pfa_idx_template) > 0) {
      # Find the end of PFA section in stored df (until next header with non-empty content or MC1)
      pfa_start_stored <- pfa_idx_stored[1]
      pfa_end_stored <- pfa_start_stored + 1
      while (pfa_end_stored <= nrow(df) && df$Header[pfa_end_stored] == "" && df$Header[pfa_end_stored + 1] != "MC1") {
        if (pfa_end_stored == nrow(df)) break
        pfa_end_stored <- pfa_end_stored + 1
      }
      
      # Find the PFA section span in template
      pfa_start_template <- pfa_idx_template[1]
      pfa_end_template <- pfa_start_template
      while (pfa_end_template < nrow(df_template) && (df_template$Header[pfa_end_template + 1] == "" || df_template$Header[pfa_end_template + 1] == "Täglich" || df_template$Header[pfa_end_template + 1] == "Monatlich")) {
        pfa_end_template <- pfa_end_template + 1
      }
      
      # Replace PFA section
      pfa_rows_to_replace <- pfa_end_template - pfa_start_template + 1
      new_pfa_section <- df_template[pfa_start_template:pfa_end_template, , drop = FALSE]
      
      if (pfa_end_stored - pfa_start_stored + 1 == pfa_rows_to_replace) {
        # Same size, just replace in place
        df[pfa_start_stored:pfa_end_stored, ] <- new_pfa_section
        needs_save <- TRUE
      }
    }
    
    # Always append rows that exist in the template but are missing from the stored table
    if (n_template > n_existing) {
      extra <- df_template[(n_existing + 1):n_template, , drop = FALSE]
      missing_cols <- setdiff(names(df), names(extra))
      if (length(missing_cols)) for (col in missing_cols) extra[[col]] <- ""
      extra <- extra[, names(df), drop = FALSE]
      df <- rbind(df, extra)
      needs_save <- TRUE
    }
    
    # The PFA block above re-copies the template on EVERY load whenever the
    # stored row count differs from the template (e.g. after a task was
    # added in Admin) and flagged a save each time -- one DB write per load,
    # also from the dashboard. Only write when the table really changed.
    if (needs_save && !identical(df, df_before)) {
      df <- order_cols(df)
      save_device_table(con, "g1", df, "<system>")
    }
  }
  
  # ---- COBAS Pro I (g4) / COBAS Pro II (g5): Mittwochs-Rhythmus ----------
  # The "14-tägig" and "Monatlich" blocks are performed on WEDNESDAYS on these
  # two devices, but were originally stored under the generic headers, whose
  # schedules resolve to Monday / a non-Wednesday 28-day cycle. Those sections
  # therefore never appeared in the daily checklist on a Wednesday.
  # This renames the headers in place. It touches ONLY the Header column of
  # header rows, never row order or task texts, so all existing checkmarks and
  # Bemerkungen stay attached to exactly the same tasks. It also runs
  # independently of the row-count guard below, because a pure rename does not
  # change the number of rows.
  if (identical(device_id, "g4") || identical(device_id, "g5")) {
    # NOTE: matched with plain `==` against string literals rather than a
    # named lookup vector -- names of a named character vector can be
    # re-encoded to the native charset on Windows, which makes umlaut keys
    # like "14-tägig" silently stop matching UTF-8 header values.
    hdr_now <- as.character(df$Header)
    old_biweekly <- hdr_now == "14-t\u00e4gig"
    old_monthly  <- hdr_now == "Monatlich"
    if (any(old_biweekly) || any(old_monthly)) {
      df$Header[old_biweekly] <- "14-t\u00e4gig (Mittwoch)"
      df$Header[old_monthly]  <- "Monatlich (Mittwoch, alle 4 Wochen)"
      save_device_table(con, device_id, order_cols(df), "<system>")
    }
  }
  
  # ---- COBAS Pro I (g4): Herunterfahren + grosses Waschrack mittwochs -------
  # Rueckmeldung aus dem Labor (21.10.2026): laut Papier-Wartungsplan
  # (Version 12.0) gehoeren "Herunterfahren" und "c503 grosses gruenes
  # Waschrack starten" (beides Mittwoch frueh) unter "Woechentlich". Fehlen
  # die beiden Aufgaben im gespeicherten Plan, werden sie hier vor dem Block
  # "Woechentlich (Mittwoch, TD)" eingefuegt. Alle nachfolgenden Zeilen
  # ruecken um 3 nach unten; Haken und Bemerkungen werden (zweiphasig ueber
  # einen negativen Haltebereich) mitverschoben, damit sie an ihrer Aufgabe
  # bleiben. Der Plan wird nur gespeichert, wenn das Verschieben geklappt hat.
  if (identical(device_id, "g4")) {
    tasks_now <- as.character(df$Task)
    has_shutdown <- any(grepl("Herunterfahren", tasks_now, fixed = TRUE))
    has_bigrack  <- any(grepl("gro(ss|ß)es grünes Waschrack", tasks_now))
    if (!has_shutdown && !has_bigrack) {
      hdr_now <- as.character(df$Header)
      n_old   <- nrow(df)
      p <- which(hdr_now == "Wöchentlich (Mittwoch, TD)")[1]
      if (is.na(p)) {
        # fallback: directly after the Taeglich block
        t1 <- which(hdr_now == "Täglich")[1]
        nxt <- if (!is.na(t1)) which(nzchar(hdr_now) & seq_len(n_old) > t1)[1] else NA
        p <- if (!is.na(nxt)) nxt else n_old + 1L
      }
      new_rows <- df[rep(1L, 3L), , drop = FALSE]
      for (cn in names(new_rows)) new_rows[[cn]] <- ""
      new_rows$Header <- c("Wöchentlich (Mittwoch)", "", "")
      new_rows$Task   <- c("", "Herunterfahren (Mittwoch früh, ND)",
                           "c503 grosses grünes Waschrack starten (Mittwoch früh, ND)")
      df_new <- rbind(if (p > 1L) df[seq_len(p - 1L), , drop = FALSE] else df[0, , drop = FALSE],
                      new_rows,
                      if (p <= n_old) df[p:n_old, , drop = FALSE] else df[0, , drop = FALSE])
      rownames(df_new) <- NULL
      ok <- TRUE
      if (p <= n_old) {
        tables <- c("task_status", "device_cell_status", "device_task_remark",
                    "device_task_remark_ack", "device_task_meta")
        OFFSET <- 1000000L
        ok <- tryCatch({
          DBI::dbWithTransaction(con, {
            for (tbl in tables) {
              DBI::dbExecute(con, sprintf(
                "UPDATE %s SET row_index = -(row_index + $1) WHERE device_id = $2 AND row_index >= $3", tbl),
                params = list(OFFSET, device_id, p))
              DBI::dbExecute(con, sprintf(
                "UPDATE %s SET row_index = -row_index - $1 + 3 WHERE device_id = $2 AND row_index <= -$1", tbl),
                params = list(OFFSET, device_id))
            }
          })
          TRUE
        }, error = function(e) {
          message("g4 Woechentlich-Mittwoch-Aufgaben: row_index-Remap fehlgeschlagen: ",
                  conditionMessage(e))
          FALSE
        })
      }
      if (isTRUE(ok)) {
        df <- df_new
        save_device_table(con, device_id, order_cols(df), "<system>")
      }
    }
  }

  # ---- Euroimmun Analyzer I (g2) / Hydrasys (g8) / Phadia 250 (g10) ------
  # Rueckmeldung aus dem Labor (Feedback 25.09.2026): auf diesen Geraeten
  # laufen woechentliche und monatliche Wartung immer an einem festen
  # Wochentag -- g2 dienstags, g8 mittwochs, g10 freitags. Die generischen
  # Header "Woechentlich"/"Monatlich" loesen dagegen auf Montag bzw. einen
  # beliebigen 28-Tage-Zyklus auf, weshalb die Bloecke nie am richtigen Tag
  # in der Tagesliste erschienen.
  # Reines Umbenennen der Header-Zeilen: Zeilenzahl und Reihenfolge bleiben
  # unveraendert, dadurch bleiben alle Haken und Bemerkungen exakt an ihrer
  # Aufgabe haengen.
  weekday_rename <- list(
    g2  = list(c("W\u00f6chentlich", "W\u00f6chentlich (Dienstag)")),
    g8  = list(c("W\u00f6chentlich", "W\u00f6chentlich (Mittwoch)"),
               c("Monatlich", "Monatlich (Mittwoch, alle 4 Wochen)")),
    g10 = list(c("W\u00f6chentlich", "W\u00f6chentlich (Freitag)")),
    # COBAS Pro I: Herunterfahren + grosses Waschrack laufen mittwochs frueh
    # (Papier-Wartungsplan Version 12.0); "Woechentlich" allein = Montag.
    g4  = list(c("W\u00f6chentlich", "W\u00f6chentlich (Mittwoch)")),
    # Optilite: monatliche Wartung am ersten Freitag des Monats (Rueckmeldung
    # 10/2026 -- lief bisher im 4-Wochen-Rhythmus ab einem Montag).
    g9  = list(c("Monatlich", "Am ersten Freitag im Monat")),
    # CS 1 / CS 2: monatliche Wartung am Tag der Wochenwartung (11/2026)
    g6  = list(c("Monatlich", "Monatlich (Mittwoch, mit Wochenwartung)")),
    g16 = list(c("Monatlich", "Monatlich (Donnerstag, mit Wochenwartung)"))
  )
  if (!is.null(weekday_rename[[device_id]])) {
    hdr_now <- as.character(df$Header)
    changed <- FALSE
    for (pair in weekday_rename[[device_id]]) {
      hit <- hdr_now == pair[1]
      if (any(hit)) { df$Header[hit] <- pair[2]; changed <- TRUE }
    }
    if (changed) save_device_table(con, device_id, order_cols(df), "<system>")
  }
  
  if (identical(device_id, "g6")) df <- migrate_cs1_lamp(con, df)
  if (device_id %in% names(CS_ORDER_REMOVE)) df <- migrate_cs_order(con, device_id, df)

  # ---- Probenannahmeplatz (g17): kombinierte Aufgabe aufteilen -----------
  # Rueckmeldung aus dem Labor: "Bestellung in der Probenannahme" und
  # "Wartung der Zentrifugen" sind zwei getrennte Taetigkeiten und muessen
  # einzeln abgehakt werden koennen. Die alte Zeile fasste beides zusammen.
  # Beim Aufteilen entsteht eine zusaetzliche Zeile -- alle nachfolgenden
  # row_index-Werte verschieben sich um 1. Damit Haken und Bemerkungen nicht
  # auf die falsche Aufgabe zeigen, wird die Historie in einem zweiphasigen
  # UPDATE (ueber einen negativen Haltebereich) mitverschoben.
  if (identical(device_id, "g17")) {
    old_txt <- "Zentrifugen: Temperatursensor s\u00e4ubern Bestellung Magazin"
    hit <- which(as.character(df$Task) == old_txt)
    if (length(hit) == 1L) {
      p <- hit[1L]
      n_old <- nrow(df)
      df$Task[p] <- "Zentrifugen: Temperatursensor s\u00e4ubern"
      new_row <- df[p, , drop = FALSE]
      new_row$Header <- ""
      new_row$Task   <- "Bestellung Magazin (Probenannahme)"
      for (cn in setdiff(names(new_row), c("Header", "Task"))) new_row[[cn]] <- ""
      df <- rbind(df[seq_len(p), , drop = FALSE], new_row,
                  if (p < n_old) df[(p + 1L):n_old, , drop = FALSE] else df[0, , drop = FALSE])
      
      if (p < n_old) {
        tables <- c("task_status", "device_cell_status",
                    "device_task_remark", "device_task_meta")
        OFFSET <- 1000000L
        tryCatch({
          DBI::dbWithTransaction(con, {
            for (tbl in tables) {
              for (k in n_old:(p + 1L))
                DBI::dbExecute(con, sprintf(
                  "UPDATE %s SET row_index = $1 WHERE device_id = $2 AND row_index = $3", tbl),
                  params = list(-(k + OFFSET), device_id, k))
              for (k in n_old:(p + 1L))
                DBI::dbExecute(con, sprintf(
                  "UPDATE %s SET row_index = $1 WHERE device_id = $2 AND row_index = $3", tbl),
                  params = list(k + 1L, device_id, -(k + OFFSET)))
            }
          })
        }, error = function(e)
          message("g17 Aufgaben-Split: row_index-Remap fehlgeschlagen: ",
                  conditionMessage(e)))
      }
      save_device_table(con, device_id, order_cols(df), "<system>")
    }
  }
  
  # ---- Probenannahmeplatz (g17): Druckerstatus je Dienst -----------------
  # Rueckmeldung aus dem Labor: "Druckerstatus aller Etikettendrucker 2X
  # taeglich kontrollieren" soll zweimal als eigene Aufgabe erscheinen --
  # einmal fuer den Tagdienst, einmal fuer den Nachtdienst. Bisher war es ein
  # Hinweisblock mit den Unterzeilen "Tagdienst (morgens)" / "Nachtdienst".
  # Reines Umbenennen an Ort und Stelle (Kopfzeile -> "Taeglich", Unterzeilen
  # -> voller Aufgabentext): Zeilenzahl und Reihenfolge bleiben gleich, alle
  # Haken und Bemerkungen bleiben an ihrer Aufgabe.
  if (identical(device_id, "g17")) {
    hdr_now  <- as.character(df$Header)
    task_now <- as.character(df$Task)
    p <- which(hdr_now == G17_DRUCKER_OLD_HEADER)
    if (length(p) == 1L && p + 2L <= nrow(df) &&
        identical(task_now[p + 1L], "Tagdienst (morgens)") &&
        identical(task_now[p + 2L], "Nachtdienst")) {
      df$Header[p]    <- "Täglich"
      df$Task[p + 1L] <- G17_DRUCKER_TD
      df$Task[p + 2L] <- G17_DRUCKER_ND
      save_device_table(con, device_id, order_cols(df), "<system>")
      try(audit_clear_task_cache(device_id), silent = TRUE)
    }
  }
  
  # ---- COBAS Pro I (g4) / COBAS Pro II (g5) migration --------------------
  # Sync stored tables with the current template so newly added task texts
  # (Taeglich / Woechentlich / TD / 14-taegig / Monatlich / Elektrodenaustausch)
  # appear without dropping existing daily entries or comments. Mirrors the g1
  # logic above: inject missing task texts only into rows that don't already
  # have one, and append any extra template rows at the end.
  # GUARD (see g1 note above): only run when row counts differ, so it can't
  # re-shuffle rows under existing checkmark history on every load.
  if ((identical(device_id, "g4") || identical(device_id, "g5")) &&
      nrow(df) != nrow(create_initial_table(device_id))) {
    df_template <- create_initial_table(device_id)
    n_existing  <- nrow(df)
    n_template  <- nrow(df_template)
    needs_save  <- FALSE
    
    # Inject template task texts only where the stored row currently has none.
    # Safe to run repeatedly: existing tasks are left untouched.
    n_min <- min(n_existing, n_template)
    for (i in seq_len(n_min)) {
      tmpl_header <- df_template$Header[i]
      tmpl_task   <- df_template$Task[i]
      # Headers: fill if stored header is empty/missing
      if (nzchar(tmpl_header) && !nzchar(df$Header[i])) {
        df$Header[i] <- tmpl_header
        needs_save <- TRUE
      }
      # Tasks: fill if this is a data row (Header == "") and Task is empty
      if (df$Header[i] == "" && nzchar(tmpl_task) && !nzchar(df$Task[i])) {
        df$Task[i] <- tmpl_task
        needs_save <- TRUE
      }
    }
    
    # Append rows that exist in the template but are missing from the stored
    # table (e.g. new sections added later).
    if (n_template > n_existing) {
      extra <- df_template[(n_existing + 1):n_template, , drop = FALSE]
      missing_cols <- setdiff(names(df), names(extra))
      if (length(missing_cols)) for (col in missing_cols) extra[[col]] <- ""
      extra <- extra[, names(df), drop = FALSE]
      df <- rbind(df, extra)
      needs_save <- TRUE
    }
    
    if (needs_save) {
      df <- order_cols(df)
      save_device_table(con, device_id, df, "<system>")
    }
  }
  
  df
}


save_device_table <- function(con, device_id, df, username) {
  df <- order_cols(df)
  base_cols <- setdiff(names(df), c("Done", "Kommentar", "Benutzer"))
  js <- jsonlite::toJSON(df[, base_cols, drop = FALSE],
                         dataframe = "rows", auto_unbox = TRUE, na = "string")
  DBI::dbExecute(
    con,
    "INSERT INTO device_tables (device_id, data_json, updated_at, updated_by)
     VALUES ($1, $2::jsonb, NOW(), $3)
     ON CONFLICT (device_id) DO UPDATE
     SET data_json = EXCLUDED.data_json, updated_at = NOW(), updated_by = EXCLUDED.updated_by",
    params = list(device_id, js, username)
  )
  # The plan structure changed -> drop the cached task names used by the
  # audit trail so later entries resolve against the new layout.
  if (exists("audit_clear_task_cache"))
    try(audit_clear_task_cache(device_id), silent = TRUE)
}

# ---- Row-level status (kept for comments/overview if you still want it) ----
load_status <- function(con, device_id) {
  if (has_column(con, "task_status", "updated_by")) {
    DBI::dbGetQuery(
      con,
      "SELECT device_id, row_index, done, comment, updated_by
         FROM task_status
        WHERE device_id = $1",
      params = list(device_id)
    )
  } else {
    DBI::dbGetQuery(
      con,
      "SELECT device_id, row_index, done, comment, NULL::text AS updated_by
         FROM task_status
        WHERE device_id = $1",
      params = list(device_id)
    )
  }
}

save_status <- function(con, device_id, df, username) {
  non_header_idx <- which(df$Header == "")
  if (!length(non_header_idx)) return(invisible(TRUE))
  
  done_vec <- if ("Done" %in% names(df)) {
    as.logical(df$Done[non_header_idx])
  } else {
    rep(FALSE, length(non_header_idx))
  }
  
  comment_vec <- if ("Kommentar" %in% names(df)) {
    as.character(df$Kommentar[non_header_idx])
  } else {
    rep("", length(non_header_idx))
  }
  
  dat <- data.frame(
    device_id  = rep(device_id, length(non_header_idx)),
    row_index  = non_header_idx,
    done       = done_vec,
    comment    = comment_vec,
    updated_by = rep(username, length(non_header_idx)),
    stringsAsFactors = FALSE
  )
  
  DBI::dbBegin(con)
  on.exit({ try(DBI::dbRollback(con), silent = TRUE) }, add = TRUE)
  
  for (i in seq_len(nrow(dat))) {
    DBI::dbExecute(
      con,
      "INSERT INTO task_status (device_id, row_index, done, comment, updated_by, updated_at)
       VALUES ($1, $2, $3, $4, $5, NOW())
       ON CONFLICT (device_id, row_index) DO UPDATE
         SET done = EXCLUDED.done,
             comment = EXCLUDED.comment,
             updated_by = EXCLUDED.updated_by,
             updated_at = NOW()",
      params = unname(as.list(dat[i, c("device_id", "row_index", "done", "comment", "updated_by")]))
    )
  }
  
  DBI::dbCommit(con); on.exit(NULL, add = FALSE)
  TRUE
}

# ---- Per-cell status helpers ----
load_cell_status <- function(con, device_id, month = NULL, year = NULL) {
  if (!is.null(month) && !is.null(year) &&
      length(month) == 1L && length(year) == 1L &&
      !is.na(month) && !is.na(year)) {
    DBI::dbGetQuery(con, "
      SELECT device_id, row_index, day, value_text, updated_by, updated_at,
             month, year
        FROM device_cell_status
       WHERE device_id = $1 AND month = $2 AND year = $3
    ", params = list(device_id, as.integer(month), as.integer(year)))
  } else {
    DBI::dbGetQuery(con, "
      SELECT device_id, row_index, day, value_text, updated_by, updated_at,
             month, year
        FROM device_cell_status
       WHERE device_id = $1
    ", params = list(device_id))
  }
}

# ---- Audit-Trail: zentrale Logfunktion --------------------------------------
# One call logs one change. Deliberately fail-safe: logging must NEVER break a
# user action, so every error is swallowed and additionally written to stderr
# (which ends up in the Shiny Server log) so a broken audit trail is still
# noticeable to an administrator.
#
# Usage:
#   log_event(con, "task.update", entity_type = "cell",
#             entity_id = "18@2026-09-14", device_id = "g5",
#             old_value = "", new_value = "NE", who = rv$user)

# Resolve a row index to a readable "Abschnitt -> Aufgabentext" label, so the
# protocol says WHAT was changed instead of only "Zeile 18". Row indices are
# unstable over time (inserting a plan row shifts them), which is exactly why
# the name is frozen into the log entry at the time of the change.
# Cached per device for the lifetime of the R process; the plan structure
# changes rarely and only via the admin UI, which clears the cache.
.audit_task_cache <- new.env(parent = emptyenv())

audit_clear_task_cache <- function(device_id = NULL) {
  if (is.null(device_id)) rm(list = ls(.audit_task_cache), envir = .audit_task_cache)
  else if (exists(device_id, envir = .audit_task_cache))
    rm(list = device_id, envir = .audit_task_cache)
  invisible(TRUE)
}

audit_task_name <- function(con, device_id, row_index) {
  ri <- suppressWarnings(as.integer(row_index))
  if (is.na(ri) || is.null(device_id) || !nzchar(device_id)) return(NA_character_)
  df <- tryCatch({
    if (exists(device_id, envir = .audit_task_cache)) {
      get(device_id, envir = .audit_task_cache)
    } else {
      d <- load_device_table(con, device_id)
      if (!is.null(d)) assign(device_id, d, envir = .audit_task_cache)
      d
    }
  }, error = function(e) NULL)
  if (is.null(df) || !nrow(df) || ri < 1 || ri > nrow(df)) return(NA_character_)
  hdrs  <- as.character(df$Header)
  tasks <- if ("Task" %in% names(df)) as.character(df$Task) else rep("", nrow(df))
  txt <- trimws(tasks[ri] %||% "")
  # Nearest non-empty header at or above the row = the schedule section.
  sec <- ""
  for (i in seq(ri, 1L)) {
    h <- trimws(hdrs[i] %||% "")
    if (nzchar(h)) { sec <- h; break }
  }
  if (!nzchar(txt)) {
    # Row carries no task -- most likely a section header itself.
    hh <- trimws(hdrs[ri] %||% "")
    return(if (nzchar(hh)) paste0("[Abschnitt] ", hh) else NA_character_)
  }
  if (nzchar(sec)) paste0(sec, " \u2192 ", txt) else txt
}

log_event <- function(con, action,
                      entity_type = NA_character_, entity_id = NA_character_,
                      device_id = NA_character_,
                      task_name = NA_character_, ref_date = NA,
                      row_index = NA_integer_,
                      old_value = NA_character_, new_value = NA_character_,
                      details = NA_character_,
                      who = NULL, role = NULL, session_id = NULL,
                      client_ip = NULL) {
  as_txt <- function(x) {
    if (is.null(x) || length(x) == 0) return(NA_character_)
    x <- as.character(x)[1]
    if (is.na(x)) return(NA_character_)
    # Keep single entries readable in the viewer and bounded in size.
    if (nchar(x) > 2000) x <- paste0(substr(x, 1, 2000), " \u2026[gekuerzt]")
    x
  }
  as_int <- function(x) {
    if (is.null(x) || length(x) == 0) return(NA_integer_)
    x <- suppressWarnings(as.integer(x)[1]); if (is.na(x)) NA_integer_ else x
  }
  as_dat <- function(x) {
    if (is.null(x) || length(x) == 0) return(NA_character_)
    d <- suppressWarnings(as.Date(x[1]))
    if (is.na(d)) NA_character_ else as.character(d)
  }
  tryCatch({
    # Build the parameters BEFORE dbExecute(): arguments such as
    # task_name = audit_task_name(...) are lazy and may run their own query.
    # Evaluated inside dbExecute() they would hit the shared connection while
    # the INSERT is already prepared ("bind message supplies 15 parameters,
    # but prepared statement requires 1") and the audit entry was lost.
    params <- list(as_txt(who), as_txt(role), as_txt(action),
                   as_txt(entity_type), as_txt(entity_id), as_txt(device_id),
                   as_txt(task_name), as_dat(ref_date), as_int(row_index),
                   as_txt(old_value), as_txt(new_value), as_txt(details),
                   as_txt(session_id), as_txt(client_ip),
                   as_txt(APP_VERSION))
    DBI::dbExecute(con, "
      INSERT INTO app_audit_log
        (username, user_role, action, entity_type, entity_id, device_id,
         task_name, ref_date, row_index,
         old_value, new_value, details, session_id, client_ip, app_version)
      VALUES ($1,$2,$3,$4,$5,$6,$7,$8::date,$9,$10,$11,$12,$13,$14,$15)
    ", params = params)
  }, error = function(e) {
    message(sprintf("[AUDIT-FEHLER] %s: %s", action, conditionMessage(e)))
    NULL
  })
  invisible(TRUE)
}

# Read the value a cell had before it is overwritten, so the audit entry can
# show old -> new. Returns "" when the cell was empty.
# Value a Nachtrag writes into a cell, or NA when nothing must be written.
# BUG 1.11.1 and earlier (Haematologie g7, 24.11.2026): the dialog shows tasks
# that are already done as ticked, and saving wrote every ticked task again as
# "checkmark (<person saving>)" -- the colleague's initials were replaced. A
# task that is already ticked is never rewritten: it keeps who did it.
nachtrag_cell_value <- function(done, opt, prev, who_for) {
  prev <- trimws(as.character(prev %||% ""))
  if (is.na(prev)) prev <- ""
  opt  <- as.character(opt %||% "")
  if (is.na(opt)) opt <- ""
  new_val <- if (isTRUE(done)) {
    if (startsWith(prev, "✓")) return(NA_character_)
    paste0("✓ (", who_for, ")")
  } else if (nzchar(opt)) {
    sub("^([A-Za-z.øØ]+).*", "\\1", opt)
  } else return(NA_character_)
  if (identical(new_val, prev)) NA_character_ else new_val
}

read_cell_value <- function(con, device_id, row_index, day, month, year) {
  tryCatch({
    r <- DBI::dbGetQuery(con, "
      SELECT value_text FROM device_cell_status
       WHERE device_id=$1 AND row_index=$2 AND day=$3 AND month=$4 AND year=$5
    ", params = list(device_id, as.integer(row_index), as.integer(day),
                     as.integer(month), as.integer(year)))
    if (nrow(r)) as.character(r$value_text[1]) %||% "" else ""
  }, error = function(e) "")
}

# `actor` = the person who actually made the entry, when an admin records it
# on behalf of a colleague (Nachtrag "Eingetragen fuer"). The cell carries the
# colleague's initials (`who`); the audit trail names the actor.
upsert_cell <- function(con, device_id, row_index, day, value_text, who,
                        month = NULL, year = NULL, actor = who) {
  if (is.null(month) || is.na(month)) month <- as.integer(format(Sys.Date(), "%m"))
  if (is.null(year)  || is.na(year))  year  <- as.integer(format(Sys.Date(), "%Y"))
  # Capture the previous state first, so the audit entry is a real before/after.
  prev <- read_cell_value(con, device_id, row_index, day, month, year)
  DBI::dbExecute(con, "
    INSERT INTO device_cell_status (device_id, row_index, day, month, year,
                                    value_text, updated_by, updated_at)
    VALUES ($1,$2,$3,$4,$5,$6,$7,NOW())
    ON CONFLICT (device_id, row_index, day, month, year) DO UPDATE
      SET value_text = EXCLUDED.value_text,
          updated_by = EXCLUDED.updated_by,
          updated_at = NOW()
  ", params = list(device_id, row_index, day,
                   as.integer(month), as.integer(year),
                   value_text, who))

  # Central "override" hook: any cell value other than NE (a checkmark, WE,
  # FT, D, …) means the task was clarified for that day, so every still-open
  # NE remark of this task up to that date is closed and stops popping up.
  # Putting this here covers ALL write paths (Tagesliste, Vortagsbanner,
  # Monatsübersicht-Grid, Admin), not just the daily checklist.
  vt <- trimws(as.character(value_text %||% ""))
  if (nzchar(vt) && !identical(vt, "NE")) {
    cell_date <- suppressWarnings(as.Date(sprintf("%04d-%02d-%02d",
                                                  as.integer(year),
                                                  as.integer(month),
                                                  as.integer(day))))
    if (!is.na(cell_date))
      tryCatch(resolve_open_ne_remarks(con, device_id, row_index, cell_date, who),
               error = function(e) NULL)
  }
  # Audit: only record a row when the value actually changed, so repeatedly
  # re-saving the same state does not flood the protocol.
  if (!identical(trimws(prev), vt))
    log_event(con,
              action      = if (!nzchar(trimws(prev))) "eintrag.neu" else "eintrag.geaendert",
              entity_type = "wartungseintrag",
              entity_id   = sprintf("Zeile %s | %02d.%02d.%04d", row_index,
                                    as.integer(day), as.integer(month),
                                    as.integer(year)),
              device_id   = device_id,
              task_name   = audit_task_name(con, device_id, row_index),
              ref_date    = sprintf("%04d-%02d-%02d", as.integer(year),
                                    as.integer(month), as.integer(day)),
              row_index   = row_index,
              old_value   = prev, new_value = vt, who = actor,
              details     = if (!identical(actor, who))
                sprintf("eingetragen von %s für %s", actor, who) else NA_character_)
  invisible(TRUE)
}

delete_cell_if_owner <- function(con, device_id, row_index, day, who,
                                 is_admin = FALSE,
                                 month = NULL, year = NULL) {
  if (is.null(month) || is.na(month)) month <- as.integer(format(Sys.Date(), "%m"))
  if (is.null(year)  || is.na(year))  year  <- as.integer(format(Sys.Date(), "%Y"))
  prev <- read_cell_value(con, device_id, row_index, day, month, year)
  n <- 0L
  if (is_admin) {
    n <- DBI::dbExecute(con, "
      DELETE FROM device_cell_status
       WHERE device_id=$1 AND row_index=$2 AND day=$3 AND month=$4 AND year=$5
    ", params = list(device_id, row_index, day,
                     as.integer(month), as.integer(year)))
  } else {
    n <- DBI::dbExecute(con, "
      DELETE FROM device_cell_status
       WHERE device_id=$1 AND row_index=$2 AND day=$3 AND month=$4 AND year=$5
         AND updated_by=$6
    ", params = list(device_id, row_index, day,
                     as.integer(month), as.integer(year), who))
  }
  if (n > 0)
    log_event(con, action = "eintrag.geloescht",
              entity_type = "wartungseintrag",
              entity_id   = sprintf("Zeile %s | %02d.%02d.%04d", row_index,
                                    as.integer(day), as.integer(month),
                                    as.integer(year)),
              device_id = device_id,
              task_name = audit_task_name(con, device_id, row_index),
              ref_date  = sprintf("%04d-%02d-%02d", as.integer(year),
                                  as.integer(month), as.integer(day)),
              row_index = row_index,
              old_value = prev, new_value = "",
              details = if (is_admin) "durch Administrator" else NA_character_,
              who = who, role = if (is_admin) "admin" else "user")
  invisible(n)
}

# Convenience: load the live (current month/year) status snapshot.
# Entries between two dates (across month boundaries), with a Date column.
# device_id = NULL -> all devices (used by the start page).
load_entries_between <- function(con, device_id = NULL, from, to) {
  a <- as.integer(format(as.Date(from), "%Y%m%d"))
  b <- as.integer(format(as.Date(to), "%Y%m%d"))
  sql <- "SELECT device_id, row_index, day, month, year, value_text, updated_by
            FROM device_cell_status
           WHERE (year * 10000 + month * 100 + day) BETWEEN $1 AND $2"
  res <- if (is.null(device_id)) {
    DBI::dbGetQuery(con, sql, params = list(a, b))
  } else {
    DBI::dbGetQuery(con, paste(sql, "AND device_id = $3"), params = list(a, b, device_id))
  }
  if (!nrow(res)) { res$date <- as.Date(character(0)); return(res) }
  res$date <- suppressWarnings(as.Date(sprintf("%04d-%02d-%02d", as.integer(res$year),
                                               as.integer(res$month), as.integer(res$day))))
  res[!is.na(res$date), , drop = FALSE]
}

load_cell_status_current <- function(con, device_id) {
  if (device_id %in% names(AUTO_WEEKEND_TASKS))
    tryCatch(auto_weekend_fill(con, device_id), error = function(e)
      message("Auto-WE ", device_id, ": ", conditionMessage(e)))
  load_cell_status(con, device_id,
                   as.integer(format(Sys.Date(), "%m")),
                   as.integer(format(Sys.Date(), "%Y")))
}

# ---- Remarks (Bemerkungen) -------------------------------------------------
# Save/update a remark for one task on one calendar date.
# keep_option = TRUE: an empty option_code keeps the stored one (used by the
# auto-save of the comment field, which does not know the reason).
#
# BUGFIX 10/2026 (Rueckmeldung: "Nicht erledigte Aufgaben" -- nach Spaeter /
# Zur Aufgabe / Als gelesen stand bei der Bemerkung ploetzlich der Name der
# Person, die das Popup angeklickt hat): Beim Oeffnen der Aufgabe wird das
# Bemerkungsfeld mit dem vorhandenen Text gefuellt; Shiny meldet das als
# Aenderung und die automatische Speicherung schrieb dieselbe Bemerkung neu --
# mit den Initialen der angemeldeten Person und mit leerem Grund (dadurch ging
# sogar "NE" verloren). Jetzt wird nur gespeichert, wenn sich Text oder Grund
# wirklich aendern; ein leerer Grund aus dem Auto-Speichern behaelt den alten.
upsert_remark <- function(con, device_id, row_index, remark_date, remark_text,
                          option_code, who, actor = who, keep_option = FALSE) {
  rt <- if (is.null(remark_text)) "" else trimws(as.character(remark_text))
  oc <- if (is.null(option_code)) NA_character_ else as.character(option_code)
  # Stored state (also for the audit trail).
  stored <- tryCatch(DBI::dbGetQuery(con, "
      SELECT remark_text, option_code FROM device_task_remark
       WHERE device_id=$1 AND row_index=$2 AND remark_date=$3
    ", params = list(device_id, row_index, as.character(remark_date))),
    error = function(e) data.frame())
  has_stored <- is.data.frame(stored) && nrow(stored) > 0
  st_txt <- if (has_stored) trimws(as.character(stored$remark_text[1] %||% "")) else ""
  st_opt <- if (has_stored) trimws(as.character(stored$option_code[1] %||% "")) else ""
  if (is.na(st_txt)) st_txt <- ""
  if (is.na(st_opt)) st_opt <- ""
  if (isTRUE(keep_option) && (is.na(oc) || !nzchar(oc)) && nzchar(st_opt)) oc <- st_opt
  # Nothing changed -> no write (keeps the original author and timestamp).
  if (has_stored && identical(st_txt, rt) &&
      identical(st_opt, if (is.na(oc)) "" else trimws(oc)))
    return(invisible(FALSE))
  if (!has_stored && !nzchar(rt) && (is.na(oc) || !nzchar(oc)))
    return(invisible(FALSE))
  prev <- if (has_stored) trimws(paste0(st_opt, " ", st_txt)) else ""
  new_txt <- trimws(paste0(if (is.na(oc)) "" else oc, " ", rt))
  audit_id <- sprintf("Zeile %s | %s", row_index,
                      format(as.Date(remark_date), "%d.%m.%Y"))
  # If both fields are empty, treat as a deletion so we don't accumulate blanks.
  if (!nzchar(rt) && (is.na(oc) || !nzchar(oc))) {
    n <- DBI::dbExecute(con, "
      DELETE FROM device_task_remark
       WHERE device_id=$1 AND row_index=$2 AND remark_date=$3
    ", params = list(device_id, row_index, as.character(remark_date)))
    if (n > 0)
      log_event(con, "bemerkung.geloescht", entity_type = "bemerkung",
                entity_id = audit_id, device_id = device_id,
                task_name = audit_task_name(con, device_id, row_index),
                ref_date = remark_date, row_index = row_index,
                old_value = prev, new_value = "", who = who)
    return(invisible())
  }
  DBI::dbExecute(con, "
    INSERT INTO device_task_remark
      (device_id, row_index, remark_date, remark_text, option_code, updated_by, updated_at)
    VALUES ($1,$2,$3,$4,$5,$6,NOW())
    ON CONFLICT (device_id, row_index, remark_date) DO UPDATE
      SET remark_text = EXCLUDED.remark_text,
          option_code = EXCLUDED.option_code,
          updated_by  = EXCLUDED.updated_by,
          updated_at  = NOW(),
          -- Re-open only when the entry newly BECOMES 'NE'. Editing the text
          -- of an already-closed remark must not resurrect the popup.
          resolved_at = CASE WHEN EXCLUDED.option_code = 'NE'
                              AND device_task_remark.option_code IS DISTINCT FROM 'NE'
                             THEN NULL ELSE device_task_remark.resolved_at END,
          resolved_by = CASE WHEN EXCLUDED.option_code = 'NE'
                              AND device_task_remark.option_code IS DISTINCT FROM 'NE'
                             THEN NULL ELSE device_task_remark.resolved_by END
  ", params = list(device_id, row_index, as.character(remark_date),
                   rt, oc, who))
  if (!identical(prev, new_txt))
    log_event(con,
              action      = if (!nzchar(prev)) "bemerkung.neu" else "bemerkung.geaendert",
              entity_type = "bemerkung", entity_id = audit_id,
              device_id   = device_id,
              task_name   = audit_task_name(con, device_id, row_index),
              ref_date    = remark_date, row_index = row_index,
              old_value   = prev, new_value = new_txt, who = actor,
              details     = {
                notes <- c(
                  if (identical(oc, "NE"))
                    "Nicht erledigt - erscheint als Hinweis bis zur Korrektur",
                  if (!identical(actor, who))
                    sprintf("eingetragen von %s für %s", actor, who))
                if (length(notes)) paste(notes, collapse = "; ") else NA_character_
              })
}

# Mark every still-open "NE – Nicht erledigt" remark of one task as resolved.
# Called whenever the same task gets a different entry (✓ erledigt, WE, FT, …)
# on `upto_date` or later: the newer entry overrides the old NE, so the login
# popup disappears for good. History stays intact -- nothing is deleted, the
# NE remains visible in the Monatsübersicht.
resolve_open_ne_remarks <- function(con, device_id, row_index, upto_date, who) {
  DBI::dbExecute(con, "
    UPDATE device_task_remark
       SET resolved_at = NOW(),
           resolved_by = $4
     WHERE device_id   = $1
       AND row_index   = $2
       AND remark_date <= $3
       AND option_code  = 'NE'
       AND resolved_at IS NULL
  ", params = list(device_id, as.integer(row_index),
                   as.character(upto_date), who %||% "system"))
}

# Close exactly one remark (the "Erledigt" button in the popup).
resolve_remark_entry <- function(con, device_id, row_index, remark_date, who) {
  DBI::dbExecute(con, "
    UPDATE device_task_remark
       SET resolved_at = NOW(),
           resolved_by = $4
     WHERE device_id = $1 AND row_index = $2 AND remark_date = $3
       AND resolved_at IS NULL
  ", params = list(device_id, as.integer(row_index),
                   as.character(remark_date), who %||% "system"))
}

# Explicitly (re-)open an NE remark -- used when a user actively clicks
# "Nicht erledigt" / picks NE again for a task that had been closed before.
reopen_ne_remark <- function(con, device_id, row_index, remark_date) {
  DBI::dbExecute(con, "
    UPDATE device_task_remark
       SET resolved_at = NULL,
           resolved_by = NULL
     WHERE device_id = $1 AND row_index = $2 AND remark_date = $3
  ", params = list(device_id, as.integer(row_index), as.character(remark_date)))
}

load_remarks_for_date <- function(con, device_id, remark_date) {
  DBI::dbGetQuery(con, "
    SELECT row_index, remark_text, option_code, updated_by, updated_at
      FROM device_task_remark
     WHERE device_id=$1 AND remark_date=$2
  ", params = list(device_id, as.character(remark_date)))
}

# ---- Per-task metadata (e.g. "zuletzt getauscht am") ----------------------
# Returns a named list (row_index -> Date) with the last-replaced date for
# every task row that has one stored.
load_task_meta_dates <- function(con, device_id) {
  res <- DBI::dbGetQuery(con, "
    SELECT row_index, last_replaced_date
      FROM device_task_meta
     WHERE device_id = $1
  ", params = list(device_id))
  out <- list()
  if (!nrow(res)) return(out)
  for (i in seq_len(nrow(res))) {
    d <- res$last_replaced_date[i]
    if (is.null(d) || is.na(d)) next
    out[[ as.character(res$row_index[i]) ]] <- as.Date(d)
  }
  out
}

save_task_meta_date <- function(con, device_id, row_index, last_replaced_date, who) {
  d <- if (is.null(last_replaced_date) || is.na(last_replaced_date)) NA_character_
  else as.character(as.Date(last_replaced_date))
  if (is.na(d)) {
    DBI::dbExecute(con, "
      DELETE FROM device_task_meta
       WHERE device_id = $1 AND row_index = $2
    ", params = list(device_id, row_index))
    return(invisible())
  }
  DBI::dbExecute(con, "
    INSERT INTO device_task_meta (device_id, row_index, last_replaced_date,
                                  updated_by, updated_at)
    VALUES ($1, $2, $3::date, $4, NOW())
    ON CONFLICT (device_id, row_index) DO UPDATE
      SET last_replaced_date = EXCLUDED.last_replaced_date,
          updated_by         = EXCLUDED.updated_by,
          updated_at         = NOW()
  ", params = list(device_id, row_index, d, who))
}

# ---- O neg-Konserven (Probenannahmeplatz) ----------------------------------
# Rueckmeldung aus dem Labor: O neg-Konserven gehen 14 Tage vor dem Verfall an
# das DRK zurueck. Die Aufgabe bekommt ein Kalenderfeld fuer das Verfallsdatum
# der naechsten Konserve; daraus wird der Ruecksendetermin berechnet und in der
# Tagesliste sowie 4 Tage vorher auf der Startseite angezeigt.
ONEG_RETURN_DAYS <- 14L
# Task (or its heading) is about O neg units? Matches "O neg", "O-neg", "Oneg".
is_oneg_task <- function(task, header = "") {
  txt <- tolower(paste(task %||% "", header %||% ""))
  grepl("o.?neg", txt)
}
oneg_return_date <- function(expiry) as.Date(expiry) - ONEG_RETURN_DAYS
# row_index -> expiry Date for one device (or all devices: device_id = NULL,
# then a data frame device_id/row_index/expiry_date).
load_task_expiry <- function(con, device_id = NULL) {
  if (is.null(device_id)) {
    return(DBI::dbGetQuery(con, "
      SELECT device_id, row_index, expiry_date FROM device_task_meta
       WHERE expiry_date IS NOT NULL"))
  }
  res <- DBI::dbGetQuery(con, "
    SELECT row_index, expiry_date FROM device_task_meta
     WHERE device_id = $1 AND expiry_date IS NOT NULL", params = list(device_id))
  out <- list()
  for (i in seq_len(nrow(res))) out[[ as.character(res$row_index[i]) ]] <- as.Date(res$expiry_date[i])
  out
}
save_task_expiry <- function(con, device_id, row_index, expiry, who) {
  d <- if (is.null(expiry) || length(expiry) == 0 || is.na(expiry)) NA_character_
       else as.character(as.Date(expiry))
  prev <- tryCatch(DBI::dbGetQuery(con, "
    SELECT expiry_date FROM device_task_meta WHERE device_id = $1 AND row_index = $2",
    params = list(device_id, row_index))$expiry_date, error = function(e) NULL)
  prev <- if (length(prev) && !is.na(prev[1])) format(as.Date(prev[1]), "%d.%m.%Y") else ""
  DBI::dbExecute(con, "
    INSERT INTO device_task_meta (device_id, row_index, expiry_date, updated_by, updated_at)
    VALUES ($1, $2, $3::date, $4, NOW())
    ON CONFLICT (device_id, row_index) DO UPDATE
      SET expiry_date = EXCLUDED.expiry_date,
          updated_by  = EXCLUDED.updated_by,
          updated_at  = NOW()
  ", params = list(device_id, row_index, d, who))
  task_name <- audit_task_name(con, device_id, row_index)
  log_event(con, "konserve.verfallsdatum", entity_type = "aufgabe",
            entity_id = sprintf("Zeile %s", row_index), device_id = device_id,
            task_name = task_name, row_index = row_index,
            old_value = prev,
            new_value = if (is.na(d)) "" else format(as.Date(d), "%d.%m.%Y"),
            details = if (is.na(d)) NA_character_ else
              sprintf("Rücksendung an das DRK am %s", format(oneg_return_date(d), "%d.%m.%Y")),
            who = who)
  invisible(TRUE)
}

# ---- Fotometerlampe (CS 2): Wechsel alle 1000 Std. / ca. 5 Wochen -----------
# Vorschlag aus dem Labor: den Lampenwechsel wie bei den O neg-Konserven mit
# einem Kalenderfeld erfassen und rechtzeitig erinnert werden. Gespeichert wird
# das Datum des letzten Wechsels (device_task_meta.last_replaced_date); der
# naechste Wechsel ist LAMP_INTERVAL_DAYS spaeter. Weitere Geraete: ID in
# LAMP_DEVICES ergaenzen.
LAMP_DEVICES       <- c("g6", "g16")   # CS1, CS2
LAMP_INTERVAL_DAYS <- 35L
is_lamp_task <- function(device_id, task) {
  isTRUE(as.character(device_id %||% "") %in% LAMP_DEVICES) &&
    grepl("fotometerlampe", tolower(as.character(task %||% "")))
}
lamp_next_due <- function(changed) as.Date(changed) + LAMP_INTERVAL_DAYS
# "heute" / "morgen" / "in 5 Tagen" / "überfällig seit 2 Tagen"
due_when_text <- function(n) {
  if (n < 0L) sprintf("überfällig seit %d Tag%s", -n, if (n == -1L) "" else "en")
  else if (n == 0L) "heute" else if (n == 1L) "morgen" else sprintf("in %d Tagen", n)
}
# All stored lamp-change dates: data frame device_id / row_index / changed.
load_lamp_dates <- function(con) {
  res <- DBI::dbGetQuery(con, "
    SELECT device_id, row_index, last_replaced_date AS changed
      FROM device_task_meta
     WHERE last_replaced_date IS NOT NULL")
  res[res$device_id %in% LAMP_DEVICES, , drop = FALSE]
}
save_lamp_change <- function(con, device_id, row_index, changed, who) {
  d <- if (is.null(changed) || length(changed) == 0 || is.na(changed)) NA_character_
       else as.character(as.Date(changed))
  prev <- tryCatch(DBI::dbGetQuery(con, "
    SELECT last_replaced_date FROM device_task_meta WHERE device_id = $1 AND row_index = $2",
    params = list(device_id, as.integer(row_index)))$last_replaced_date, error = function(e) NULL)
  prev <- if (length(prev) && !is.na(prev[1])) format(as.Date(prev[1]), "%d.%m.%Y") else ""
  DBI::dbExecute(con, "
    INSERT INTO device_task_meta (device_id, row_index, last_replaced_date, updated_by, updated_at)
    VALUES ($1, $2, $3::date, $4, NOW())
    ON CONFLICT (device_id, row_index) DO UPDATE
      SET last_replaced_date = EXCLUDED.last_replaced_date,
          updated_by         = EXCLUDED.updated_by,
          updated_at         = NOW()
  ", params = list(device_id, as.integer(row_index), d, who))
  task_name <- audit_task_name(con, device_id, row_index)
  log_event(con, "lampe.gewechselt", entity_type = "aufgabe",
            entity_id = sprintf("Zeile %s", row_index), device_id = device_id,
            task_name = task_name, row_index = row_index,
            old_value = prev,
            new_value = if (is.na(d)) "" else format(as.Date(d), "%d.%m.%Y"),
            details = if (is.na(d)) NA_character_ else
              sprintf("Nächster Lampenwechsel am %s", format(lamp_next_due(d), "%d.%m.%Y")),
            who = who)
  invisible(TRUE)
}

# Detect tasks that end with "zuletzt getauscht am:" -> render a date input.
is_last_replaced_task <- function(text) {
  if (is.null(text) || is.na(text)) return(FALSE)
  grepl("zuletzt\\s+getauscht\\s+am\\s*:", text, ignore.case = TRUE)
}

# Pull the replacement period in months from the task description, e.g.
# "alle 2 Monate" -> 2L. Returns NA if no period is mentioned.
extract_replacement_months <- function(text) {
  if (is.null(text) || is.na(text)) return(NA_integer_)
  m <- regmatches(text, regexpr("alle\\s+(\\d+)\\s+Monat", text, ignore.case = TRUE))
  if (!length(m) || !nzchar(m)) return(NA_integer_)
  # gsub, not sub: sub() removed only "alle " and left "2 Monat", so the
  # interval was always NA and the COBAS electrode reminder never appeared.
  as.integer(gsub("\\D+", "", m))
}

# Compute the next due date for a "zuletzt getauscht am" replacement task.
# Rule (per CL request): the replacement always happens on the FIRST Wednesday
# of the target month (= last_replaced + period), shifted to the next workday
# if that Wednesday is a public holiday. Returns NA if either input is missing.
replacement_next_due <- function(last_replaced, months) {
  last_replaced <- suppressWarnings(as.Date(last_replaced))
  months        <- suppressWarnings(as.integer(months))
  if (length(last_replaced) != 1L || is.na(last_replaced) ||
      length(months) != 1L || is.na(months) || months <= 0L) return(as.Date(NA))
  lt <- as.POSIXlt(last_replaced)
  lt$mday <- 1L
  lt$mon  <- lt$mon + months
  target_month_first <- as.Date(lt)
  wednesday_of_month(target_month_first, which = 1L)
}

# Snap a chosen date to the most appropriate working Wednesday in the same
# calendar month (next Wednesday on/after `d`, falling back to previous
# Wednesday if that overflows the month, then shifted past holidays).
snap_to_working_wednesday <- function(d) {
  d <- suppressWarnings(as.Date(d))
  if (length(d) != 1L || is.na(d)) return(as.Date(NA))
  iso <- as.integer(format(d, "%u"))
  if (iso == 3L && is_workday(d)) return(d)
  cand_fwd <- next_wednesday(d)
  cand_bwd <- cand_fwd - 7L
  pick <- if (as.integer(format(cand_fwd, "%m")) == as.integer(format(d, "%m")))
    cand_fwd else cand_bwd
  shift_to_next_workday(pick)
}

# All remarks (Bemerkungen) for one calendar month — used to surface
# other users' comments in the Monatsübersicht table.
load_remarks_for_month <- function(con, device_id, month, year) {
  DBI::dbGetQuery(con, "
    SELECT row_index, remark_date,
           EXTRACT(DAY FROM remark_date)::int AS day,
           remark_text, option_code, updated_by, updated_at
      FROM device_task_remark
     WHERE device_id = $1
       AND EXTRACT(MONTH FROM remark_date) = $2
       AND EXTRACT(YEAR  FROM remark_date) = $3
  ", params = list(device_id, as.integer(month), as.integer(year)))
}

# Open items for the login reminder ("Nicht erledigte Aufgaben"). ONLY tasks
# explicitly marked "NE – Nicht erledigt" and not yet resolved are returned:
# every other option code (WE, FT, Ø, W.e., ne, D, sQ) is documentation for
# the Monatsübersicht and must never trigger a popup, and a plain remark
# without an option code is a note, not an open task.
# `for_user` additionally hides entries that this user personally marked as
# read ("Als gelesen markieren"), unless the remark was edited afterwards.
# Set only_open = FALSE to get the old behaviour (all remarks of the period).
load_recent_remarks <- function(con, device_id, today = Sys.Date(),
                                days_back = 14L, include_today = FALSE,
                                only_open = TRUE, for_user = NULL) {
  upper <- if (isTRUE(include_today)) today + 1L else today
  filter_sql <- if (isTRUE(only_open))
    "AND r.option_code = 'NE' AND r.resolved_at IS NULL"
  else
    "AND ( (r.remark_text IS NOT NULL AND r.remark_text <> '')
        OR (r.option_code IS NOT NULL AND r.option_code <> '') )"
  who <- if (is.null(for_user) || !nzchar(as.character(for_user)))
    "" else as.character(for_user)
  ack_sql <- if (nzchar(who))
    "AND NOT EXISTS (
       SELECT 1 FROM device_task_remark_ack a
        WHERE a.device_id   = r.device_id
          AND a.row_index   = r.row_index
          AND a.remark_date = r.remark_date
          AND a.username    = $4
          AND a.acked_update_at >= r.updated_at
     )" else ""
  prm <- list(device_id,
              as.character(today - as.integer(days_back)),
              as.character(upper))
  if (nzchar(who)) prm <- c(prm, list(who))
  DBI::dbGetQuery(con, sprintf("
    SELECT r.row_index, r.remark_date, r.remark_text, r.option_code,
           r.updated_by, r.updated_at
      FROM device_task_remark r
     WHERE r.device_id = $1
       AND r.remark_date >= $2
       AND r.remark_date <  $3
       %s
       %s
     ORDER BY r.remark_date DESC, r.row_index ASC
  ", filter_sql, ack_sql), params = prm)
}

# "Als gelesen markieren": personal acknowledgement of one open remark.
# Stores the remark's current updated_at, so a later edit to that remark
# makes it resurface for this user as well.
ack_remark_for_user <- function(con, device_id, row_index, remark_date, who) {
  DBI::dbExecute(con, "
    INSERT INTO device_task_remark_ack
      (device_id, row_index, remark_date, username, acked_update_at, acked_at)
    SELECT r.device_id, r.row_index, r.remark_date, $4, r.updated_at, NOW()
      FROM device_task_remark r
     WHERE r.device_id = $1 AND r.row_index = $2 AND r.remark_date = $3
    ON CONFLICT (device_id, row_index, remark_date, username) DO UPDATE
      SET acked_update_at = EXCLUDED.acked_update_at,
          acked_at        = NOW()
  ", params = list(device_id, as.integer(row_index),
                   as.character(remark_date), as.character(who)))
}

# Delete a single remark identified by (device_id, row_index, remark_date).
# Hard delete -- kept for admin/cleanup use only. The "Erledigt" button in the
# popup no longer deletes: it calls resolve_remark_entry() so the entry stays
# documented in the Monatsübersicht and only stops triggering the reminder.
delete_remark <- function(con, device_id, row_index, remark_date) {
  DBI::dbExecute(con, "
    DELETE FROM device_task_remark
     WHERE device_id = $1 AND row_index = $2 AND remark_date = $3
  ", params = list(device_id, as.integer(row_index), as.character(remark_date)))
}

# ---- Info / Wartung bei Bedarf ---------------------------------------------
# Freitext-Notizen je Gerät und Tag (Tabelle device_info_note), siehe
# ensure_schema(). Vorschlag aus dem Labor (COBAS Pro, 23.10.2026).
INFO_NOTE_LABEL     <- "Info / Wartung bei Bedarf"
INFO_NOTE_MAX_DAYS  <- 120L    # so weit zurück darf ein Datum gewählt werden
INFO_NOTE_MAX_CHARS <- 2000L

load_info_notes <- function(con, device_id, from, to) {
  DBI::dbGetQuery(con, "
    SELECT id, note_date, EXTRACT(DAY FROM note_date)::int AS day,
           note_text, created_by, created_at, updated_by, updated_at
      FROM device_info_note
     WHERE device_id = $1 AND note_date BETWEEN $2 AND $3
       AND deleted_at IS NULL
     ORDER BY note_date, created_at
  ", params = list(device_id, as.character(as.Date(from)), as.character(as.Date(to))))
}

load_info_notes_for_month <- function(con, device_id, month, year) {
  first <- as.Date(sprintf("%04d-%02d-01", as.integer(year), as.integer(month)))
  last  <- seq(first, by = "month", length.out = 2L)[2] - 1L
  load_info_notes(con, device_id, first, last)
}

# Returns the new id (invisible), or NA when the text is empty.
add_info_note <- function(con, device_id, note_date, note_text, who, role = NULL) {
  txt <- trimws(as.character(note_text %||% ""))
  if (is.na(txt) || !nzchar(txt)) return(invisible(NA_integer_))
  if (nchar(txt) > INFO_NOTE_MAX_CHARS) txt <- substr(txt, 1L, INFO_NOTE_MAX_CHARS)
  d <- as.Date(note_date)
  res <- DBI::dbGetQuery(con, "
    INSERT INTO device_info_note (device_id, note_date, note_text, created_by)
    VALUES ($1, $2, $3, $4)
    RETURNING id
  ", params = list(device_id, as.character(d), txt, who))
  id <- as.integer(res$id[1])
  log_event(con, "info.neu", entity_type = "info",
            entity_id = sprintf("Info %d | %s", id, format(d, "%d.%m.%Y")),
            device_id = device_id, task_name = INFO_NOTE_LABEL,
            ref_date = as.character(d), new_value = txt, who = who, role = role)
  invisible(id)
}

get_info_note <- function(con, id) {
  DBI::dbGetQuery(con, "
    SELECT id, device_id, note_date, note_text, created_by
      FROM device_info_note WHERE id = $1 AND deleted_at IS NULL
  ", params = list(as.integer(id)))
}

# Edit date and/or text. Users may edit their own notes, admins every note.
# Returns 1 when saved, 0 when not allowed / not found, -2 when nothing changed.
update_info_note <- function(con, id, note_date, note_text, who,
                             is_admin = FALSE, role = NULL) {
  txt <- trimws(as.character(note_text %||% ""))
  if (is.na(txt) || !nzchar(txt)) return(0L)
  if (nchar(txt) > INFO_NOTE_MAX_CHARS) txt <- substr(txt, 1L, INFO_NOTE_MAX_CHARS)
  prev <- get_info_note(con, id)
  if (!nrow(prev)) return(0L)
  own <- identical(as.character(prev$created_by[1]), as.character(who))
  if (!own && !isTRUE(is_admin)) return(0L)
  d <- as.Date(note_date)
  old_d <- as.Date(prev$note_date[1])
  old_txt <- as.character(prev$note_text[1])
  if (identical(old_txt, txt) && isTRUE(old_d == d)) return(-2L)
  n <- DBI::dbExecute(con, "
    UPDATE device_info_note
       SET note_date = $2, note_text = $3, updated_by = $4, updated_at = NOW()
     WHERE id = $1 AND deleted_at IS NULL
  ", params = list(as.integer(id), as.character(d), txt, who))
  if (n > 0) {
    fmt <- function(x, t) paste0(format(x, "%d.%m.%Y"), ": ", t)
    log_event(con, "info.geaendert", entity_type = "info",
              entity_id = sprintf("Info %d | %s", as.integer(id), format(d, "%d.%m.%Y")),
              device_id = prev$device_id[1], task_name = INFO_NOTE_LABEL,
              ref_date = as.character(d),
              old_value = fmt(old_d, old_txt), new_value = fmt(d, txt),
              details = if (!own) paste("durch Administrator; verfasst von",
                                        prev$created_by[1]) else NA_character_,
              who = who, role = role)
  }
  as.integer(n)
}

# Soft delete. Users may delete their own notes, admins every note.
# Returns the number of deleted notes (0 or 1).
delete_info_note <- function(con, id, who, is_admin = FALSE, role = NULL) {
  prev <- DBI::dbGetQuery(con, "
    SELECT device_id, note_date, note_text, created_by
      FROM device_info_note WHERE id = $1 AND deleted_at IS NULL
  ", params = list(as.integer(id)))
  if (!nrow(prev)) return(0L)
  own <- identical(as.character(prev$created_by[1]), as.character(who))
  if (!own && !isTRUE(is_admin)) return(0L)
  n <- DBI::dbExecute(con, "
    UPDATE device_info_note SET deleted_at = NOW(), deleted_by = $2
     WHERE id = $1 AND deleted_at IS NULL
  ", params = list(as.integer(id), who))
  if (n > 0) {
    d <- as.Date(prev$note_date[1])
    log_event(con, "info.geloescht", entity_type = "info",
              entity_id = sprintf("Info %d | %s", as.integer(id), format(d, "%d.%m.%Y")),
              device_id = prev$device_id[1], task_name = INFO_NOTE_LABEL,
              ref_date = as.character(d), old_value = prev$note_text[1],
              new_value = "",
              details = if (!own) paste("durch Administrator; verfasst von",
                                        prev$created_by[1]) else NA_character_,
              who = who, role = role)
  }
  as.integer(n)
}

# HTML table of info notes (daily view and Monatsübersicht). `can_delete` is
# a function(created_by) -> TRUE/FALSE deciding whether the bin is shown.
info_notes_table <- function(notes, can_delete = function(by) FALSE) {
  cell <- "padding:4px 8px; border-bottom:1px solid #e6ebf1; vertical-align:top;"
  tags$table(
    class = "info-note-table",
    style = "width:100%; border-collapse:collapse; font-size:13px;",
    tags$thead(tags$tr(lapply(c("Datum", "Info", "Von", ""), function(h)
      tags$th(style = paste(cell, "text-align:left; background:#eef3f8;"), h)))),
    tags$tbody(lapply(seq_len(nrow(notes)), function(i) {
      by <- as.character(notes$created_by[i] %||% "")
      ed <- if ("updated_by" %in% names(notes)) as.character(notes$updated_by[i]) else NA_character_
      if (length(ed) != 1L || is.na(ed)) ed <- ""
      tags$tr(
        tags$td(style = paste(cell, "white-space:nowrap;"),
                format(as.Date(notes$note_date[i]), "%d.%m.%Y")),
        tags$td(style = paste(cell, "white-space:pre-wrap;"),
                as.character(notes$note_text[i])),
        tags$td(style = paste(cell, "white-space:nowrap;"), by,
                if (nzchar(ed))
                  tags$div(style = "color:#777; font-size:11px;",
                           if (identical(ed, by)) "(geändert)"
                           else sprintf("(geändert von %s)", ed))),
        tags$td(style = paste(cell, "width:1%; white-space:nowrap;"),
                if (isTRUE(can_delete(by)))
                  tags$button(type = "button", class = "btn btn-link btn-xs info-edit",
                              `data-id` = notes$id[i], title = "Info bearbeiten",
                              style = "color:#003B73; padding:0 4px;",
                              icon("pen")),
                if (isTRUE(can_delete(by)))
                  tags$button(type = "button", class = "btn btn-link btn-xs info-del",
                              `data-id` = notes$id[i], title = "Info löschen",
                              style = "color:#c62828; padding:0 4px;",
                              icon("trash")))
      )
    }))
  )
}

# ---- PDF-Report ohne LaTeX (cairo_pdf) -------------------------------------
# Zeichnet den Wartungsplan direkt mit Base-R-Grafik in ein PDF (Querformat
# A4). Es wird weder LaTeX/xelatex noch pandoc oder eine .Rmd-Vorlage
# benoetigt, damit der Export auch auf einem Server ohne TeX funktioniert.
#
# Layout: Monatsuebersicht -- alle Tage des Monats stehen nebeneinander auf
# einer Seite. Passen nicht alle Aufgaben auf eine Seite, werden sie auf
# Folgeseiten fortgesetzt (die Abschnittsueberschrift wird wiederholt).
#
# In den Tagesfeldern stehen bei erledigten Aufgaben die Namenskuerzel der
# Person, die abgezeichnet hat (aus device_cell_status.updated_by), sonst der
# eingetragene Code (WE, FT, NE ...). Dafuer wird `initials_df` benoetigt --
# ein data.frame mit den Spalten row_index, day und updated_by.
# ---- PDF Monatsuebersicht: Aufgabentext umbrechen (1.11.1) ------------------
# Breite der Spalte "Aufgabe" auf A4 quer (36 von 100 Einheiten, abzueglich
# Rand) und Schriftgroesse der Aufgaben. Gemessen wird mit cairo, wie beim
# echten PDF.
PDF_TASK_COL_IN     <- 3.95
PDF_TASK_CEX        <- 0.5
PDF_TASK_MAX_LINES  <- 3L
PDF_EXTRA_LINE_FRAC <- 0.6
# Bricht jeden Text wortweise so um, dass jede Zeile hoechstens width_in Zoll
# breit ist. Mehr als max_lines Zeilen: letzte Zeile endet mit "...".
# Liefert eine Liste von Zeichenvektoren (eine Zeile je Element).
wrap_pdf_task_lines <- function(texts, width_in = PDF_TASK_COL_IN,
                                cex = PDF_TASK_CEX,
                                max_lines = PDF_TASK_MAX_LINES) {
  if (!length(texts)) return(list())
  tmp <- tempfile(fileext = ".pdf")
  prev_dev <- grDevices::dev.cur()
  ok <- tryCatch({ grDevices::cairo_pdf(tmp, width = 11.69, height = 8.27); TRUE },
                 error = function(e) FALSE)
  if (!ok) grDevices::pdf(tmp, width = 11.69, height = 8.27)
  meas_dev <- grDevices::dev.cur()
  on.exit({
    grDevices::dev.off(meas_dev)
    if (prev_dev > 1L) try(grDevices::dev.set(prev_dev), silent = TRUE)
    unlink(tmp)
  }, add = TRUE)
  graphics::plot.new()
  w <- function(x) graphics::strwidth(x, units = "inches", cex = cex)
  lapply(texts, function(txt) {
    txt <- trimws(gsub("\\s+", " ", as.character(txt %||% "")))
    if (is.na(txt) || !nzchar(txt)) return("")
    if (w(txt) <= width_in) return(txt)
    words <- strsplit(txt, " ", fixed = TRUE)[[1]]
    lines <- character(0); cur <- ""
    for (wd in words) {
      cand <- if (nzchar(cur)) paste(cur, wd) else wd
      if (nzchar(cur) && w(cand) > width_in) { lines <- c(lines, cur); cur <- wd }
      else cur <- cand
    }
    lines <- c(lines, cur)
    if (length(lines) > max_lines) {
      lines <- lines[seq_len(max_lines)]
      last <- lines[max_lines]
      while (nchar(last) > 1 && w(paste0(last, "\u2026")) > width_in)
        last <- substr(last, 1, nchar(last) - 1)
      lines[max_lines] <- paste0(trimws(last), "\u2026")
    }
    lines
  })
}
