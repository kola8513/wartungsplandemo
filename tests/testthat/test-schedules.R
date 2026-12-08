# Faelligkeiten: Ist jede Aufgabe jedes Geraets an den richtigen Tagen faellig?
#
# Prueft die echte Logik der App (is_header_due_on / is_task_relevant_on aus
# server() in app.R) gegen unabhaengig formulierte Regeln (helper-schedule.R)
# fuer JEDEN Tag von zwei Jahren (09.09.2026-08.09.2028, zwei Jahreswechsel) und JEDE Rubrik jedes
# Geraets -- aus den Vorlagen der App und aus dem Stand der Produktion.

S <- load_schedule_functions()
DAYS <- seq(as.Date("2026-09-09"), as.Date("2028-09-08"), by = "day")

templates <- do.call(rbind, lapply(DEVICE_IDS, function(did) {
  df <- create_initial_table(did)
  data.frame(device = did, row = seq_len(nrow(df)),
             header = trimws(df$Header), task = trimws(df$Task))
}))
production <- read.csv(test_path("fixtures", "produktion_plaene.csv"),
                       encoding = "UTF-8", stringsAsFactors = FALSE)
production[is.na(production)] <- ""

all_headers <- function(plans) unique(plans$header[nzchar(plans$header)])

test_that("jede Rubrik ist ein bekannter Zeitplan oder eine Zwischenueberschrift", {
  for (plans in list(templates, production)) {
    for (h in all_headers(plans)) {
      known <- h %in% SCHEDULE_HEADER_NAMES || h %in% NON_SCHEDULE_HEADERS ||
        is_oneg_task("", h)
      expect_true(known, info = paste("unbekannte Rubrik:", h))
    }
  }
})

test_that("jeder Zeitplan wird an genau den richtigen Tagen faellig (zwei Jahre)", {
  schedules <- intersect(SCHEDULE_HEADER_NAMES, c(all_headers(templates), all_headers(production)))
  for (h in schedules) {
    want <- vapply(DAYS, function(d) isTRUE(expected_due(h, d)), logical(1))
    got  <- vapply(DAYS, function(d) isTRUE(S$is_header_due_on(h, d)), logical(1))
    wrong <- DAYS[want != got]
    if (!h %in% SCHEDULE_HEADERS_NO_DUE_DATE)
      expect_true(sum(got) > 0, info = paste(h, "- nie faellig"))
    expect_equal(length(wrong), 0L,
                 info = sprintf("%s: abweichend an %s", h, paste(format(head(wrong, 6)), collapse = ", ")))
  }
})

test_that("woechentliche Zeitplaene: genau der genannte Wochentag, jede Woche", {
  wd_of <- c("Montag" = 1, "Dienstag" = 2, "Mittwoch" = 3, "Donnerstag" = 4, "Freitag" = 5)
  for (h in grep("^Wöchentlich \\(", SCHEDULE_HEADER_NAMES, value = TRUE)) {
    day <- wd_of[[sub("^Wöchentlich \\(([A-Za-z]+).*", "\\1", h)]]
    due <- DAYS[vapply(DAYS, function(d) isTRUE(S$is_header_due_on(h, d)), logical(1))]
    expect_true(all(format(due, "%u") == as.character(day)), info = h)
    expect_true(all(diff(due) == 7), info = paste(h, "- nicht jede Woche"))
  }
})

test_that("Zyklen: 4-Wochen-Rubriken alle 28 Tage, 14-taegig alle 14 Tage", {
  check_spacing <- function(h, n) {
    due <- DAYS[vapply(DAYS, function(d) isTRUE(S$is_header_due_on(h, d)), logical(1))]
    expect_true(length(due) >= 2, info = paste(h, "- (fast) nie faellig"))
    bad <- which(as.integer(diff(due)) != n)
    expect_equal(length(bad), 0L, info = sprintf("%s: Abstand %s Tage zwischen %s",
      h, paste(as.integer(diff(due))[bad], collapse = "/"),
      paste(format(due[bad]), format(due[bad + 1]), sep = " und ", collapse = "; ")))
  }
  for (h in c("Monatlich (Dienstag, alle 4 Wochen)", "Monatlich (Mittwoch, alle 4 Wochen)",
              "Monatlich (Freitag, alle 4 Wochen)")) check_spacing(h, 28L)
  check_spacing("14-tägig (Mittwoch)", 14L)
})

test_that("monatliche Termine am ersten Dienstag/Freitag und quartalsweise nie am Wochenende", {
  for (h in c("Am ersten Dienstag im Monat", "Am ersten Freitag im Monat", "Quartalsweise", "Monatlich")) {
    due <- DAYS[vapply(DAYS, function(d) isTRUE(S$is_header_due_on(h, d)), logical(1))]
    expect_false(any(format(due, "%u") %in% c("6", "7")), info = paste(h, "faellt aufs Wochenende"))
  }
  q <- DAYS[vapply(DAYS, function(d) isTRUE(S$is_header_due_on("Quartalsweise", d)), logical(1))]
  expect_equal(length(q), 8L)                                  # 4 pro Jahr
})

test_that("'Bei Bedarf' ist nie faellig und nie ueberfaellig", {
  for (h in c("Bei Bedarf", "Wartung bei Bedarf")) {
    expect_false(any(vapply(DAYS, function(d) S$is_task_relevant_on(h, d), logical(1))))
  }
})

test_that("jede Aufgabe jedes Geraets laesst sich fuer jeden Tag ohne Fehler auswerten", {
  for (plans in list(templates, production)) {
    for (did in unique(plans$device)) {
      p <- plans[plans$device == did, ]
      eff <- S$schedule_header_of_rows(data.frame(Header = p$header, Task = p$task))
      expect_equal(length(eff), nrow(p), info = did)
      for (r in which(!nzchar(p$header) & nzchar(p$task))) {
        res <- vapply(DAYS, function(d) S$is_task_relevant_on(eff[r], d), logical(1))
        expect_false(anyNA(res), info = paste(did, p$task[r]))
      }
    }
  }
})

test_that("Uhrzeiten in Aufgaben werden erkannt (rote 'Jetzt faellig'-Hinweise)", {
  expect_equal(S$extract_task_time("XN Check Level 1 (6:15)"), "06:15")
  expect_equal(S$extract_task_time("Tosoh Kontrollen Level 1+2 (Bis 07:00)"), "07:00")
  expect_equal(S$extract_task_time("Kontrolle 18:00 Uhr"), "18:00")
  expect_true(is.na(S$extract_task_time("Abfall entleeren")))
})

test_that("Regression: heute (22.10.2026) behobene Fehler bleiben behoben", {
  d <- as.Date
  # 1) Wochenende unabhaengig von der Spracheinstellung (weekdays() ist deutsch)
  old <- Sys.getlocale("LC_TIME")
  for (loc in c("German_Germany.1252", "de_DE.UTF-8", "C")) {
    if (!nzchar(suppressWarnings(Sys.setlocale("LC_TIME", loc)))) next
    expect_equal(first_workday_of_month(d("2026-08-17")), d("2026-08-03"), info = loc)
    expect_true(is_biweekly_monday(d("2026-09-14")), info = loc)
  }
  Sys.setlocale("LC_TIME", old)
  # 2) Datumsreihen aus seq() (ganzzahlig gespeichert) werden erkannt
  oct <- seq(d("2026-10-01"), d("2026-10-31"), by = "day")
  expect_true(any(vapply(oct, is_first_workday_of_quarter, logical(1))))
  expect_true(any(vapply(oct, function(x) is_due_28day_cycle(x, COBAS_WEDNESDAY_ANCHOR), logical(1))))
  # 3) 14-taegig ueber den Jahreswechsel 2026/27 (Jahr mit 53 KW)
  expect_true(is_biweekly_wednesday(d("2026-12-30")))
  expect_false(is_biweekly_wednesday(d("2027-01-06")))
  expect_true(is_biweekly_wednesday(d("2027-01-13")))
  # 4) Austauschintervalle (COBAS Elektroden) werden gelesen
  expect_equal(extract_replacement_months("ISE-Na+, K+, Cl- Elektrode (ca. alle 2 Monate)"), 2L)
  expect_equal(extract_replacement_months("ISE-Referenzelektrode (alle 6 Monate)"), 6L)
  # 5) unbekannter Code fuehrt nicht zum Absturz
  expect_equal(option_full_label("Tech"), "Tech")
})

test_that("Monatsuebersicht markiert die faelligen Tage (gelb) richtig", {
  # COBAS Pro I, Oktober 2026: 4-Wochen-Wartung am Mi 07.10., woechentlich mittwochs
  df <- create_initial_table("g4")
  cells <- S$due_cells_for_month(df, 10L, 2026L, data.frame(), data.frame())
  hdr <- S$schedule_header_of_rows(df)
  r_monthly <- which(hdr == "Monatlich (Mittwoch, alle 4 Wochen)")[1]
  r_weekly  <- which(hdr == "Wöchentlich (Mittwoch, TD)")[1]
  days_of <- function(r) sort(as.integer(sub(".*_", "", grep(paste0("^", r - 1L, "_"), names(cells), value = TRUE))))
  expect_equal(days_of(r_monthly), 7L)
  expect_equal(days_of(r_weekly), c(7L, 14L, 21L, 28L))
  # Probenannahme, Oktober 2026: quartalsweise am Do 01.10., erster Freitag 02.10.
  df17 <- create_initial_table("g17")
  c17 <- S$due_cells_for_month(df17, 10L, 2026L, data.frame(), data.frame())
  h17 <- S$schedule_header_of_rows(df17)
  rq <- which(h17 == "Quartalsweise")[1]; rf <- which(h17 == "Am ersten Freitag im Monat")[1]
  expect_equal(sort(as.integer(sub(".*_", "", grep(paste0("^", rq - 1L, "_"), names(c17), value = TRUE)))), 1L)
  expect_equal(sort(as.integer(sub(".*_", "", grep(paste0("^", rf - 1L, "_"), names(c17), value = TRUE)))), 2L)
})
