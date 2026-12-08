# =============================================================================
# 06_pdf_helpers.R
# PDF export of the maintenance plan via cairo_pdf (no LaTeX).
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# =============================================================================


render_wartungsplan_pdf <- function(file, table_data, device_label, month_str,
                                    report_date, serials = list(),
                                    footer_text = "", version_str = "",
                                    sel_month = NULL, sel_year = NULL,
                                    option_meanings = NULL,
                                    initials_df = NULL,
                                    remarks_df = NULL,
                                    info_df = NULL) {

  # Umlaute zuverlaessig in die PDF-Schrift bringen.
  old_lc <- Sys.getlocale("LC_CTYPE")
  suppressWarnings(tryCatch(Sys.setlocale("LC_CTYPE", "de_DE.UTF-8"),
                            error = function(e) NULL))
  if (Sys.getlocale("LC_CTYPE") %in% c("C", "POSIX"))
    suppressWarnings(tryCatch(Sys.setlocale("LC_CTYPE", "C.UTF-8"),
                              error = function(e) NULL))
  on.exit(suppressWarnings(try(Sys.setlocale("LC_CTYPE", old_lc), silent = TRUE)),
          add = TRUE)

  col_primary <- "#003B73"; col_accent  <- "#136377"
  col_row_alt <- "#eef3f8"; col_border  <- "#c2cede"
  col_done    <- "#0a7d34"; col_note    <- "#7a5d00"
  col_weekend <- "#0f2f52"

  if (is.null(table_data) || !nrow(table_data))
    table_data <- data.frame(Header = "", Task = "Keine Aufgaben hinterlegt.",
                             stringsAsFactors = FALSE)
  if (!"Header" %in% names(table_data)) table_data$Header <- ""
  if (!"Task"   %in% names(table_data)) table_data$Task   <- ""

  has_my <- !is.null(sel_month) && !is.null(sel_year) &&
            !is.na(sel_month) && !is.na(sel_year)
  day_date <- function(dnum) {
    if (!has_my) return(NA)
    tryCatch(as.Date(sprintf("%04d-%02d-%02d", sel_year, sel_month, dnum)),
             error = function(e) NA, warning = function(w) NA)
  }

  # Gueltige Tagesspalten fuer den gewaehlten Monat bestimmen.
  day_cols <- intersect(as.character(1:31), names(table_data))
  ndays_in_month <- 31L
  if (has_my) {
    nm <- if (sel_month == 12) as.Date(sprintf("%04d-01-01", sel_year + 1))
          else as.Date(sprintf("%04d-%02d-01", sel_year, sel_month + 1))
    ndays_in_month <- as.integer(nm - as.Date(sprintf("%04d-%02d-01", sel_year, sel_month)))
  }
  valid_days <- intersect(as.character(seq_len(ndays_in_month)), day_cols)
  vd_int <- suppressWarnings(as.integer(valid_days))
  vd_int <- vd_int[!is.na(vd_int)]
  if (!length(vd_int)) vd_int <- seq_len(ndays_in_month)

  wd_letter <- function(dnum) {
    dt <- day_date(dnum); if (is.na(dt)) return("")
    c("Mo","Di","Mi","Do","Fr","Sa","So")[as.integer(format(dt, "%u"))]
  }
  is_weekend <- function(dnum) {
    dt <- day_date(dnum); if (is.na(dt)) return(FALSE)
    as.integer(format(dt, "%u")) >= 6
  }
  day_week <- function(dnum) {
    dt <- day_date(dnum); if (is.na(dt)) return(NA_integer_)
    as.integer(format(dt, "%V"))
  }

  # Tage nicht mehr nach Kalenderwoche aufteilen: die Monatsuebersicht zeigt
  # alle Tage des Monats nebeneinander auf einer Seite.
  days_all <- sort(vd_int)

  # ---- Namenskuerzel je (Zeile, Tag) nachschlagbar machen -------------------
  ini_map <- new.env(parent = emptyenv())
  if (!is.null(initials_df) && is.data.frame(initials_df) && nrow(initials_df) &&
      all(c("row_index", "day") %in% names(initials_df))) {
    who_col <- if ("updated_by" %in% names(initials_df)) "updated_by" else NA_character_
    if (!is.na(who_col)) for (i in seq_len(nrow(initials_df))) {
      who <- trimws(as.character(initials_df[[who_col]][i]))
      if (is.na(who) || !nzchar(who)) next
      assign(paste0(initials_df$row_index[i], "_", initials_df$day[i]), who, envir = ini_map)
    }
  }
  lookup_ini <- function(ri, d) {
    k <- paste0(ri, "_", d)
    if (exists(k, envir = ini_map, inherits = FALSE)) get(k, envir = ini_map) else ""
  }

  # R ersetzt Zeichen, die es im eingestellten Zeichensatz nicht darstellen
  # kann, durch Platzhalter der Form <U+00D8>. Das passiert z. B. bei den
  # Namen benannter Vektoren (OPTION_MEANINGS) auf Servern ohne UTF-8-Locale.
  # Hier werden solche Platzhalter wieder in das echte Zeichen zurueckgewandelt.
  fix_uplus <- function(x) {
    x <- enc2utf8(as.character(x))
    m <- regmatches(x, gregexpr("<U\\+[0-9A-Fa-f]{4,6}>", x))
    for (i in seq_along(x)) {
      if (!length(m[[i]])) next
      for (tok in unique(m[[i]])) {
        cp <- strtoi(substr(tok, 4, nchar(tok) - 1), 16L)
        ch <- tryCatch(intToUtf8(cp), error = function(e) "")
        if (nzchar(ch)) x[i] <- gsub(tok, ch, x[i], fixed = TRUE)
      }
    }
    x
  }

  # Text zentriert in eine Tagesspalte schreiben und dabei so weit
  # verkleinern, dass er nicht in die Nachbarspalte laeuft. Notwendig, weil
  # Namenskuerzel unterschiedlich lang sind (z. B. "ab" gegenueber "abcd").
  fit_text <- function(x, y, txt, cell_w, col, font = 1, base_cex = 0.46,
                       min_cex = 0.24) {
    txt <- fix_uplus(txt)
    if (!nzchar(txt)) return(invisible(NULL))
    avail <- cell_w * 0.88
    cex <- base_cex
    w <- strwidth(txt, cex = cex, font = font)
    if (w > avail && w > 0) cex <- max(min_cex, cex * avail / w)
    # Passt es selbst beim kleinsten Schriftgrad nicht, wird gekuerzt.
    if (strwidth(txt, cex = cex, font = font) > avail) {
      while (nchar(txt) > 1 && strwidth(txt, cex = cex, font = font) > avail)
        txt <- substr(txt, 1, nchar(txt) - 1)
    }
    text(x, y, txt, cex = cex, col = col, font = font)
  }

  # ---- Zeilenumbruch: Aufgaben in Bloecke aufteilen, die auf eine Seite
  # passen. Leere Zeilen (weder Abschnitt noch Aufgabe) werden verworfen,
  # damit keine Luecken entstehen.
  keep <- nzchar(trimws(as.character(table_data$Header))) |
          nzchar(trimws(as.character(table_data$Task)))
  row_ids <- which(keep)
  if (!length(row_ids)) row_ids <- 1L

  y_top <- 86.5; foot_reserve <- 12
  avail_h <- y_top - (foot_reserve + 2)

  # 1.11.1: Aufgabentexte vollstaendig (vorher nach 56 Zeichen mit "..."
  # abgeschnitten, z. B. "MVZ Del QC Validation (Tel: ...) - Low + high..."):
  # lange Texte werden auf bis zu 3 Zeilen umbrochen, die Zeile wird hoeher.
  task_lines <- wrap_pdf_task_lines(
    vapply(row_ids, function(ri) {
      t <- as.character(table_data$Task[ri]); if (is.na(t)) "" else fix_uplus(t)
    }, character(1)),
    width_in = PDF_TASK_COL_IN, cex = PDF_TASK_CEX)
  n_lines <- setNames(integer(nrow(table_data)), NULL)
  n_lines[row_ids] <- vapply(task_lines, length, integer(1))
  is_hdr_row <- nzchar(trimws(as.character(table_data$Header)))
  n_lines[is_hdr_row] <- 1L
  task_lines_of <- vector("list", nrow(table_data))
  task_lines_of[row_ids] <- task_lines

  # Zeilenhoehe so waehlen, dass moeglichst wenige Seiten entstehen, ohne die
  # Schrift unleserlich zu machen (+1 fuer die Tages-Kopfzeile). Jede weitere
  # Textzeile einer Aufgabe zaehlt PDF_EXTRA_LINE_FRAC Zeilenhoehen.
  units_of <- function(ids) 1 + PDF_EXTRA_LINE_FRAC * (pmax(n_lines[ids], 1L) - 1L)
  row_h <- max(1.9, min(3.0, avail_h / (sum(units_of(row_ids)) + 1)))
  row_hs <- row_h * units_of(seq_len(nrow(table_data)))

  # Bloecke nach Hoehe statt nach Zeilenzahl (Reserve: Tages-Kopfzeile und
  # wiederholte Abschnittszeile auf Folgeseiten).
  chunk_rows <- function(ids) {
    cap <- avail_h - 2 * row_h
    out <- list(); cur <- integer(0); used <- 0
    for (ri in ids) {
      h <- row_hs[ri]
      if (length(cur) && used + h > cap) {
        out[[length(out) + 1L]] <- cur; cur <- integer(0); used <- 0
      }
      cur <- c(cur, ri); used <- used + h
    }
    if (length(cur)) out[[length(out) + 1L]] <- cur
    out
  }
  row_chunks <- chunk_rows(row_ids)

  # Zu welchem Abschnitt gehoert eine Zeile (fuer die Wiederholung der
  # Ueberschrift auf Folgeseiten).
  section_of <- character(nrow(table_data))
  cur <- ""
  for (i in seq_len(nrow(table_data))) {
    h <- trimws(as.character(table_data$Header[i]))
    if (!is.na(h) && nzchar(h)) cur <- h
    section_of[i] <- cur
  }

  opened <- tryCatch({
    cairo_pdf(file, width = 11.69, height = 8.27, onefile = TRUE); TRUE
  }, error = function(e) FALSE)
  if (!opened) pdf(file, width = 11.69, height = 8.27)
  on.exit(try(dev.off(), silent = TRUE), add = TRUE)

  n_chunks <- length(row_chunks)

  # ---- Bemerkungen (wie die Liste unter der Monatsuebersicht) --------------
  # Rueckmeldung aus dem Labor: das PDF soll die Bemerkungen enthalten. Im
  # Raster markiert ein blaues * jede Zelle mit Bemerkung; die Texte folgen
  # als Liste auf eigenen Seiten am Ende.
  rem_map <- new.env(parent = emptyenv())
  rem_items <- list()
  if (is.data.frame(remarks_df) && nrow(remarks_df)) {
    rmk <- remarks_df
    txt <- trimws(as.character(rmk$remark_text)); txt[is.na(txt)] <- ""
    rmk <- rmk[nzchar(txt), , drop = FALSE]
    if (nrow(rmk)) {
      rmk <- rmk[order(as.Date(rmk$remark_date), rmk$row_index), , drop = FALSE]
      for (i in seq_len(nrow(rmk))) {
        ri <- as.integer(rmk$row_index[i]); dd <- as.integer(rmk$day[i])
        if (is.na(ri) || ri < 1 || ri > nrow(table_data)) next
        assign(paste0(ri, "_", dd), TRUE, envir = rem_map)
        dc <- as.character(dd)
        val <- if (dc %in% names(table_data)) trimws(as.character(table_data[[dc]][ri])) else ""
        if (is.na(val)) val <- ""
        opt <- trimws(as.character(rmk$option_code[i] %||% "")); if (is.na(opt)) opt <- ""
        entry <- if (startsWith(val, "✓") || startsWith(val, "X")) {
          who_e <- lookup_ini(ri, dd); if (nzchar(who_e)) paste0("erledigt (", who_e, ")") else "erledigt"
        } else if (nzchar(val)) sub(" .*$", "", val) else if (nzchar(opt)) opt else "–"
        task <- as.character(table_data$Task[ri]); if (is.na(task) || !nzchar(task)) task <- sprintf("Zeile %d", ri)
        who <- as.character(rmk$updated_by[i] %||% ""); if (is.na(who)) who <- ""
        rem_items[[length(rem_items) + 1L]] <- list(
          date = format(as.Date(rmk$remark_date[i]), "%d.%m.%Y"),
          task = strwrap(fix_uplus(task), width = 70),
          entry = fix_uplus(entry),
          text = strwrap(fix_uplus(as.character(rmk$remark_text[i])), width = 88),
          who = fix_uplus(who))
      }
    }
  }
  # Info / Wartung bei Bedarf: in dieselbe Liste, nach Datum einsortiert.
  if (is.data.frame(info_df) && nrow(info_df)) {
    for (i in seq_len(nrow(info_df))) {
      txt <- trimws(as.character(info_df$note_text[i]))
      if (is.na(txt) || !nzchar(txt)) next
      who <- as.character(info_df$created_by[i] %||% ""); if (is.na(who)) who <- ""
      rem_items[[length(rem_items) + 1L]] <- list(
        date = format(as.Date(info_df$note_date[i]), "%d.%m.%Y"),
        task = strwrap(INFO_NOTE_LABEL, width = 70),
        entry = "Info",
        text = strwrap(fix_uplus(txt), width = 88),
        who = fix_uplus(who))
    }
    # order() is stable: remarks of one day keep their row order.
    rem_items <- rem_items[order(as.Date(vapply(rem_items, function(it) it$date, ""),
                                         "%d.%m.%Y"))]
  }
  has_info <- any(vapply(rem_items, function(it) identical(it$entry, "Info"), logical(1)))
  rem_line_h <- 1.9
  rem_top <- 84.5; rem_bottom <- 6
  rem_chunks <- list()
  if (length(rem_items)) {
    cur <- list(); used <- 0
    for (it in rem_items) {
      h <- rem_line_h * max(length(it$task), length(it$text), 1L) + 0.6
      if (length(cur) && used + h > (rem_top - rem_bottom - rem_line_h)) {
        rem_chunks[[length(rem_chunks) + 1L]] <- cur; cur <- list(); used <- 0
      }
      it$h <- h; cur[[length(cur) + 1L]] <- it; used <- used + h
    }
    if (length(cur)) rem_chunks[[length(rem_chunks) + 1L]] <- cur
  }
  n_pages  <- n_chunks + length(rem_chunks)
  page_no  <- 0L

  draw_page <- function(days_vec, ids, chunk_idx) {
    page_no <<- page_no + 1L
    par(mar = c(0.4, 0.4, 0.4, 0.4), oma = c(0, 0, 0, 0))
    plot.new(); plot.window(xlim = c(0, 100), ylim = c(0, 100), xaxs = "i", yaxs = "i")

    # Kopfleiste
    rect(0, 93.5, 100, 100, col = col_primary, border = NA)
    text(1.5, 96.7, "WARTUNGSPLAN", col = "white", cex = 1.45, font = 2, adj = 0)
    text(98.5, 97.4, month_str, col = "white", cex = 1.05, font = 2, adj = 1)
    sub_lbl <- if (n_chunks > 1) sprintf("Monats\u00fcbersicht \u2013 Teil %d/%d",
                                        chunk_idx, n_chunks) else "Monats\u00fcbersicht"
    text(98.5, 94.8, sub_lbl, col = "white", cex = 0.72, adj = 1)

    # Geraet + Metadaten
    text(1.5, 91.6, device_label, cex = 1.02, font = 2, adj = 0, col = col_primary)
    meta <- paste0("Erstellt: ", report_date,
                   if (nzchar(version_str)) paste0("   Version: ", version_str) else "")
    text(98.5, 91.6, meta, cex = 0.78, adj = 1, col = "#555555")
    if (length(serials)) {
      sn_txt <- paste(vapply(names(serials), function(n) {
        sn <- serials[[n]]$sn %||% ""
        if (nzchar(sn)) paste0(n, ": SN ", sn) else n
      }, character(1)), collapse = "    |    ")
      if (nzchar(sn_txt)) text(1.5, 89.2, sn_txt, cex = 0.68, adj = 0, col = "#333333")
    }
    segments(1.5, 88.0, 98.5, 88.0, col = col_accent, lwd = 1.4)

    # Tabellengeometrie. Bei der Monatsuebersicht stehen bis zu 31 Spalten
    # nebeneinander, deshalb faellt die Aufgabenspalte schmaler aus.
    x_left <- 1.5; x_right <- 98.5
    task_w <- 36
    grid_x0 <- x_left + task_w
    nd <- length(days_vec)
    cell_w <- (x_right - grid_x0) / max(nd, 1)

    # Kopfzeile: Tagesnummern + Wochentagskuerzel
    rect(x_left, y_top - row_h, x_right, y_top, col = col_primary, border = NA)
    text(x_left + 0.8, y_top - row_h / 2, "Aufgabe", col = "white",
         cex = 0.7, font = 2, adj = 0)
    for (k in seq_len(nd)) {
      d  <- days_vec[k]
      cx <- grid_x0 + (k - 0.5) * cell_w
      if (is_weekend(d))
        rect(grid_x0 + (k - 1) * cell_w, y_top - row_h,
             grid_x0 + k * cell_w, y_top, col = col_weekend, border = NA)
      text(cx, y_top - row_h * 0.35, as.character(d), col = "white",
           cex = if (nd > 24) 0.5 else 0.6, font = 2)
      wl <- wd_letter(d)
      if (nzchar(wl)) text(cx, y_top - row_h * 0.75, wl, col = "#bcd3ea",
                           cex = if (nd > 24) 0.36 else 0.42)
    }

    # Trennlinien zwischen den Kalenderwochen: bei 31 Spalten nebeneinander
    # laesst sich die Tabelle sonst nur schwer zeilenweise lesen.
    wk_breaks <- integer(0)
    if (nd > 1) {
      wks <- vapply(days_vec, day_week, integer(1))
      if (!all(is.na(wks)))
        wk_breaks <- which(c(FALSE, wks[-1] != wks[-nd] & !is.na(wks[-1]) & !is.na(wks[-nd])))
    }

    yr <- y_top - row_h

    # Auf Folgeseiten den laufenden Abschnitt als Kontext wiederholen.
    first_id <- ids[1]
    lead_sec <- section_of[first_id]
    starts_with_header <- nzchar(trimws(as.character(table_data$Header[first_id])))
    if (chunk_idx > 1 && nzchar(lead_sec) && !starts_with_header) {
      yb <- yr - row_h
      rect(x_left, yb, x_right, yr, col = col_accent, border = NA)
      text(x_left + 0.8, (yr + yb) / 2, paste0(lead_sec, "  (Fortsetzung)"),
           col = "white", cex = 0.62, font = 2, adj = 0)
      yr <- yb
    }

    shade <- 0L
    for (ri in ids) {
      hdr  <- as.character(table_data$Header[ri]); if (is.na(hdr)) hdr <- ""
      task <- as.character(table_data$Task[ri]);   if (is.na(task)) task <- ""
      yb <- yr - row_hs[ri]
      if (nzchar(trimws(hdr))) {
        rect(x_left, yb, x_right, yr, col = col_accent, border = NA)
        text(x_left + 0.8, (yr + yb) / 2, fix_uplus(hdr), col = "white",
             cex = 0.62, font = 2, adj = 0)
        shade <- 0L
      } else {
        shade <- shade + 1L
        fill <- if ((shade %% 2L) == 0L) col_row_alt else "white"
        rect(x_left, yb, x_right, yr, col = fill, border = col_border, lwd = 0.4)
        # Wochenendspalten leicht hinterlegen, damit sich die Spalten auf dem
        # Ausdruck leichter zuordnen lassen.
        for (k in seq_len(nd)) if (is_weekend(days_vec[k]))
          rect(grid_x0 + (k - 1) * cell_w, yb, grid_x0 + k * cell_w, yr,
               col = "#dde6f1", border = NA)
        lab <- paste(task_lines_of[[ri]] %||% fix_uplus(task), collapse = "\n")
        text(x_left + 0.8, (yr + yb) / 2, lab, cex = PDF_TASK_CEX, adj = 0,
             col = "#1a1a1a")
        for (k in seq_len(nd)) {
          d   <- days_vec[k]
          cxl <- grid_x0 + (k - 1) * cell_w
          segments(cxl, yb, cxl, yr, col = col_border, lwd = 0.3)
          dc  <- as.character(d)
          val <- if (dc %in% names(table_data)) as.character(table_data[[dc]][ri]) else ""
          if (!is.na(val) && nzchar(val)) {
            cx <- grid_x0 + (k - 0.5) * cell_w
            if (startsWith(val, "\u2713") || startsWith(val, "X")) {
              # Erledigt: statt eines Hakens das Namenskuerzel der Person
              # eintragen, die abgezeichnet hat. Ist ausnahmsweise kein
              # Kuerzel hinterlegt (z. B. Altbestand), bleibt ein Haken.
              who <- lookup_ini(ri, d)
              if (nzchar(who)) {
                fit_text(cx, (yr + yb) / 2, who, cell_w, col_done, font = 2)
              } else {
                cy <- (yr + yb) / 2
                hw <- min(cell_w * 0.22, row_h * 0.42)
                hh <- row_h * 0.30
                lines(c(cx - hw, cx - hw * 0.25, cx + hw),
                      c(cy + hh * 0.05, cy - hh, cy + hh),
                      col = col_done, lwd = 1.6, lend = 1, ljoin = 1)
              }
            } else {
              fit_text(cx, (yr + yb) / 2, sub(" .*$", "", val), cell_w, col_note)
            }
          }
          if (exists(paste0(ri, "_", d), envir = rem_map, inherits = FALSE))
            text(cxl + cell_w * 0.86, yr - row_h * 0.3, "*", cex = 0.62, font = 2, col = "#1565c0")
        }
        segments(grid_x0 + nd * cell_w, yb, grid_x0 + nd * cell_w, yr,
                 col = col_border, lwd = 0.3)
      }
      yr <- yb
    }

    # Wochentrenner ueber die gesamte Tabellenhoehe nachziehen.
    if (length(wk_breaks)) {
      y_bot_tbl <- yr
      for (k in wk_breaks)
        segments(grid_x0 + (k - 1) * cell_w, y_bot_tbl,
                 grid_x0 + (k - 1) * cell_w, y_top, col = col_accent, lwd = 0.9)
    }
    segments(grid_x0, yr, grid_x0, y_top, col = col_accent, lwd = 0.9)

    # Legende (unten links)
    if (!is.null(option_meanings) && length(option_meanings)) {
      ly <- foot_reserve - 1.5
      text(x_left, ly + 1.2, "Legende:", cex = 0.6, font = 2, adj = 0, col = col_primary)
      text(x_left + 8.5, ly + 1.2,
           "Namensk\u00fcrzel im Tagesfeld = Aufgabe von dieser Person erledigt.",
           cex = 0.45, adj = 0, col = col_done, font = 3)
      if (length(rem_items))
        text(x_left + 46, ly + 1.2,
             "* = Bemerkung vorhanden (Liste Bemerkungen am Ende)",
             cex = 0.45, adj = 0, col = "#1565c0", font = 3)
      codes <- fix_uplus(names(option_meanings))
      per_col <- ceiling(length(codes) / 2)
      col_w <- 34
      for (i in seq_along(codes)) {
        coln <- (i - 1) %/% per_col
        rown <- (i - 1) %%  per_col
        text(x_left + coln * col_w, ly - rown * 1.7,
             sprintf("%s = %s", codes[i], fix_uplus(option_meanings[[i]])),
             cex = 0.42, adj = 0, col = "#333333")
      }
    }

    # Unterschriftszeile (unten rechts)
    sig_y <- 3.5
    segments(72, sig_y, 88, sig_y, col = "#333333", lwd = 0.6)
    text(80, sig_y - 1.4, "Datum", cex = 0.5, col = "#555555")
    segments(90, sig_y, 98.5, sig_y, col = "#333333", lwd = 0.6)
    text(94.25, sig_y - 1.4, "Unterschrift", cex = 0.5, col = "#555555")

    if (nzchar(footer_text)) text(x_left, 0.8, footer_text, cex = 0.5, adj = 0, col = "#888888")
    text(98.5, 0.8, sprintf("Seite %d von %d", page_no, n_pages),
         cex = 0.5, adj = 1, col = "#888888")
  }

  for (cidx in seq_along(row_chunks))
    draw_page(days_all, row_chunks[[cidx]], cidx)

  draw_remarks_page <- function(items, part, n_parts) {
    page_no <<- page_no + 1L
    par(mar = c(0.4, 0.4, 0.4, 0.4), oma = c(0, 0, 0, 0))
    plot.new(); plot.window(xlim = c(0, 100), ylim = c(0, 100), xaxs = "i", yaxs = "i")
    rect(0, 93.5, 100, 100, col = col_primary, border = NA)
    text(1.5, 96.7, "WARTUNGSPLAN", col = "white", cex = 1.45, font = 2, adj = 0)
    text(98.5, 97.4, month_str, col = "white", cex = 1.05, font = 2, adj = 1)
    rem_title <- if (has_info) "Bemerkungen / Info" else "Bemerkungen"
    text(98.5, 94.8, if (n_parts > 1) sprintf("%s – Teil %d/%d", rem_title, part, n_parts) else rem_title,
         col = "white", cex = 0.72, adj = 1)
    text(1.5, 91.6, device_label, cex = 1.02, font = 2, adj = 0, col = col_primary)
    text(98.5, 91.6, paste0("Erstellt: ", report_date), cex = 0.78, adj = 1, col = "#555555")
    segments(1.5, 88.0, 98.5, 88.0, col = col_accent, lwd = 1.4)
    cols <- c(date = 1.5, task = 10, entry = 44, text = 54.5, who = 91.5)
    yr <- rem_top + rem_line_h
    rect(1.5, yr - rem_line_h, 98.5, yr, col = col_primary, border = NA)
    for (nm in names(cols))
      text(cols[[nm]] + 0.6, yr - rem_line_h / 2,
           c(date = "Datum", task = "Aufgabe", entry = "Eintrag", text = "Bemerkung", who = "Von")[[nm]],
           col = "white", cex = 0.6, font = 2, adj = 0)
    yr <- yr - rem_line_h
    shade <- FALSE
    for (it in items) {
      yb <- yr - it$h
      rect(1.5, yb, 98.5, yr, col = if (shade) col_row_alt else "white", border = col_border, lwd = 0.4)
      shade <- !shade
      ytxt <- yr - rem_line_h * 0.6
      text(cols[["date"]] + 0.6, ytxt, it$date, cex = 0.55, adj = 0, col = "#1a1a1a")
      for (j in seq_along(it$task))
        text(cols[["task"]] + 0.6, ytxt - (j - 1) * rem_line_h, it$task[j], cex = 0.55, adj = 0, col = "#1a1a1a")
      text(cols[["entry"]] + 0.6, ytxt, it$entry, cex = 0.55, adj = 0, font = 2,
           col = if (startsWith(it$entry, "erledigt")) col_done
                 else if (identical(it$entry, "Info")) col_primary else "#a02218")
      for (j in seq_along(it$text))
        text(cols[["text"]] + 0.6, ytxt - (j - 1) * rem_line_h, it$text[j], cex = 0.55, adj = 0, col = "#1a1a1a")
      text(cols[["who"]] + 0.6, ytxt, it$who, cex = 0.55, adj = 0, col = "#1a1a1a")
      yr <- yb
    }
    if (nzchar(footer_text)) text(1.5, 0.8, footer_text, cex = 0.5, adj = 0, col = "#888888")
    text(98.5, 0.8, sprintf("Seite %d von %d", page_no, n_pages), cex = 0.5, adj = 1, col = "#888888")
  }
  for (k in seq_along(rem_chunks))
    draw_remarks_page(rem_chunks[[k]], k, length(rem_chunks))

  invisible(file)
}
