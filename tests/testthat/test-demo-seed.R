# Synthetische Demo-Daten (R/08_demo.R, demo_plan_entries): ohne Datenbank.
# Prueft, dass die erzeugten Eintraege zur Faelligkeitslogik der App passen.

# Nur Funktionen und DEMO_*-Konstanten aus R/08_demo.R laden -- die Datei
# selbst prueft beim Laden die Datenbank (check_db_env, demo_claim_database).
load_demo_generator <- function() {
  env <- new.env(parent = environment(load_demo_generator))
  for (e in as.list(parse(file.path(APP_ROOT, "R", "08_demo.R"), encoding = "UTF-8", keep.source = FALSE))) {
    if (!is.call(e) || !identical(e[[1]], as.name("<-")) || !is.name(e[[2]])) next
    nm <- as.character(e[[2]]); rhs <- e[[3]]
    is_fun <- is.call(rhs) && identical(rhs[[1]], as.name("function"))
    if (is_fun || grepl("^(DEMO_|\\.demo_sched$)", nm)) eval(e, env)
  }
  env
}
G <- load_demo_generator()
S <- G$demo_app_schedule(file.path(APP_ROOT, "app.R"), parent = G)
OCT <- seq(as.Date("2026-10-01"), as.Date("2026-10-22"), by = "day")
TODAY <- as.Date("2026-10-22"); NOW <- as.POSIXct("2026-10-22 16:30:00", tz = "Europe/Berlin")

gen <- function(did, seed = 20261022) {
  set.seed(seed)
  G$demo_plan_entries(create_initial_table(did), did, OCT, TODAY, NOW, S)
}

test_that("Generator laedt die Faelligkeitslogik der App", {
  expect_true(is.function(S$is_header_due_on))
  expect_true(is.function(S$schedule_header_of_rows))
})

test_that("jeder Eintrag liegt auf einem Tag, den die App als faellig zeigt", {
  for (did in DEVICE_IDS) {
    df <- create_initial_table(did); res <- gen(did)
    if (!nrow(res$cells)) next
    eff <- S$schedule_header_of_rows(df)
    raw <- G$demo_raw_headers(trimws(df$Header))
    for (k in seq_len(nrow(res$cells))) {
      r <- res$cells$row_index[k]; d <- res$cells$ref_date[k]
      ok <- if (nzchar(eff[r])) isTRUE(S$is_header_due_on(eff[r], d))
            else identical(raw[r], "Arbeitstäglich") && is_workday(d)
      expect_true(ok, info = sprintf("%s Zeile %d am %s (%s)", did, r, format(d), eff[r]))
    }
  }
})

test_that("WE nur am Wochenende, FT nur an Feiertagen, 'Bei Bedarf' nie", {
  for (did in DEVICE_IDS) {
    df <- create_initial_table(did); c <- gen(did)$cells
    if (!nrow(c)) next
    wd <- as.integer(format(c$ref_date, "%u"))
    expect_true(all(wd[c$value_text == "WE"] %in% 6:7), info = did)
    expect_true(all(is_de_holiday(c$ref_date[c$value_text == "FT"])), info = did)
    eff <- S$schedule_header_of_rows(df)
    expect_false(any(eff[c$row_index] %in% SCHEDULE_HEADERS_NO_DUE_DATE), info = did)
  }
})

test_that("nur fiktive Kuerzel, nur bekannte Codes", {
  for (did in DEVICE_IDS) {
    c <- gen(did)$cells
    if (!nrow(c)) next
    expect_true(all(c$updated_by %in% G$DEMO_STAFF %||% c("abe", "kmu", "lsc", "tno", "jwe")), info = did)
    codes <- unique(sub("^✓ \\(.*\\)$", "TICK", c$value_text))
    expect_true(all(codes %in% c("TICK", "WE", "FT", "NE", "Ø")), info = paste(did, paste(codes, collapse = ",")))
  }
})

test_that("gleiches Datum -> gleiche Daten (reproduzierbar)", {
  expect_identical(gen("g7")$cells, gen("g7")$cells)
  expect_false(identical(gen("g7", 1)$cells$value_text, gen("g7", 2)$cells$value_text))
})

test_that("COBAS Pro I: 4-Wochen-Wartung im Oktober 2026 nur am Mi 07.10.", {
  df <- create_initial_table("g4"); c <- gen("g4")$cells
  eff <- S$schedule_header_of_rows(df)
  days <- unique(c$ref_date[eff[c$row_index] == "Monatlich (Mittwoch, alle 4 Wochen)"])
  expect_equal(days, as.Date("2026-10-07"))
})

test_that("Beispielwerte fuer Lampe, COBAS-Austausch und O neg sind plausibel", {
  today <- as.Date("2026-11-09")
  lamp <- G$demo_plan_meta(create_initial_table("g16"), "g16", today)
  expect_equal(nrow(lamp), 1L)
  expect_equal(lamp_next_due(lamp$last_replaced_date), today + 3L)

  cobas <- G$demo_plan_meta(create_initial_table("g4"), "g4", today)
  expect_equal(nrow(cobas), 3L)
  expect_true(replacement_next_due(cobas$last_replaced_date[1], 2L) <= today)     # jetzt faellig
  expect_true(replacement_next_due(cobas$last_replaced_date[2], 3L) > today)      # noch Zeit

  oneg <- G$demo_plan_meta(create_initial_table("g17"), "g17", today)
  expect_equal(oneg_return_date(oneg$expiry_date), today + 6L)

  expect_equal(nrow(G$demo_plan_meta(create_initial_table("g7"), "g7", today)), 0L)
  expect_true(all(G$demo_info_notes(today)$created_by %in% G$DEMO_STAFF))
})

test_that("Bemerkungen passen zur Aufgabe; Kontrollen nie NE/Oe (Rueckmeldung 17.11.2026)", {
  devs <- c(paste0("g", 1:11), "g15", "g16", "g17")
  cells <- list(); rems <- list()
  for (s in 1:12) for (did in devs) {
    x <- gen(did, seed = s)
    if (nrow(x$cells))   cells[[length(cells) + 1]]  <- x$cells
    if (nrow(x$remarks)) rems[[length(rems) + 1]]    <- cbind(x$remarks, task = create_initial_table(did)$Task[x$remarks$row_index])
  }
  cells <- do.call(rbind, cells); rems <- do.call(rbind, rems)
  kind_c <- vapply(cells$task_name, G$demo_task_kind, "")
  past <- cells$ref_date < TODAY
  # Kontrollen/QC/Temperaturen: an vergangenen Arbeitstagen nur Haken (oder WE/FT)
  must <- kind_c %in% G$DEMO_NO_SKIP_KINDS
  expect_false(any(cells$value_text[must] %in% c("NE", "\u00d8")))
  expect_true(any(must & past))
  # jede Bemerkung stammt aus der Liste ihrer Aufgabenart
  kind_r <- vapply(rems$task, G$demo_task_kind, "")
  ok <- mapply(function(t, k, code) t %in% (if (identical(code, "NE")) G$DEMO_NE_TEXTS[[k]] else G$DEMO_NOTE_TEXTS[[k]]),
               rems$remark_text, kind_r, rems$option_code)
  expect_true(all(ok))
  expect_false(any(grepl("Probenaufkommen|Drogentest", rems$remark_text)))
  # Beispiele: Blutbild-/Gerinnungskontrollen sind QC
  expect_equal(G$demo_task_kind("XN Check Level 1 (6:15)"), "qc")
  expect_equal(G$demo_task_kind("Drogentest-Kontrolle positiv/negativ im Wechsel"), "qc")
  expect_equal(G$demo_task_kind("Rotrol N Sigma / APTEM"), "qc")
  expect_equal(G$demo_task_kind("ACU1: Kontrolle und Reinigung der Zentrifugenbecher"), "wartung")
})

test_that("Demo zeigt die gewuenschten Geraete nicht und keine 'Letzte Bemerkung' (24.11.2026)", {
  expect_setequal(G$DEMO_HIDDEN_DEVICES, c("g5", "g8", "g11", "g15", "g16"))
  app <- readLines(file.path(APP_ROOT, "app.R"), encoding = "UTF-8", warn = FALSE)
  expect_true(any(grepl("lr_i <- NULL   # Demo: keine 'Letzte Bemerkung'", app, fixed = TRUE)))
  expect_false(any(grepl("lr_i <- last_remarks[[", app, fixed = TRUE)))
})

test_that("Demo: keine Geraete-Kennungen (g1 ...) und kein Aufgaben-Fenster nach dem Start", {
  app <- readLines(file.path(APP_ROOT, "app.R"), encoding = "UTF-8", warn = FALSE)
  expect_equal(sum(grepl("# Demo: ohne Geraete-Kennung", app, fixed = TRUE)), 4L)
  srv <- readLines(file.path(APP_ROOT, "R", "09_demo_server.R"), encoding = "UTF-8", warn = FALSE)
  expect_false(any(grepl("show_due_tasks_dialog(", srv, fixed = TRUE)))
})
