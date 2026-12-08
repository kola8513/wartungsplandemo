# Loads the schedule logic of the app UNCHANGED from server() in app.R:
# is_header_due_on(), is_task_relevant_on() and their helpers live inside
# server(), so they are taken from there (the same code the lab uses) and
# evaluated in an environment that sees the app modules.
load_schedule_functions <- function(app_file = file.path(APP_ROOT, "app.R")) {
  wanted <- c("extract_task_time", "classify_task_urgency", "is_header_due_on",
              "is_task_relevant_on", "EARLY_WINDOW_DAYS", "ALWAYS_DUE_HEADERS",
              "has_due_dates", "next_due_within", "early_entry_for",
              "schedule_header_of_rows", "last_due_on_or_before", "due_cells_for_month")
  exprs <- parse(app_file, encoding = "UTF-8", keep.source = FALSE)
  is_server <- function(e) is.call(e) && identical(e[[1]], as.name("<-")) &&
    identical(e[[2]], as.name("server"))
  srv <- Find(is_server, as.list(exprs))
  if (is.null(srv)) stop("server() not found in app.R")
  env <- new.env(parent = environment(load_schedule_functions))
  for (e in as.list(srv[[3]][[3]])[-1]) {            # statements of server()'s body
    if (is.call(e) && identical(e[[1]], as.name("<-")) && is.name(e[[2]]) &&
        as.character(e[[2]]) %in% wanted)
      eval(e, env)
  }
  missing <- setdiff(wanted, ls(env))
  if (length(missing)) stop("not found in server(): ", paste(missing, collapse = ", "))
  env
}

# Devices of the app (g12-g14 are out of service, see ensure_schema()).
DEVICE_IDS <- c(paste0("g", 1:11), "g15", "g16", "g17")

# A known "14-taegig (Mittwoch)" date (CHANGELOG 1.3.0, COBAS Pro I/II): from
# here on, every 14th day.
BIWEEKLY_WED_ANCHOR <- as.Date("2026-09-09")

# Independent reference: what each schedule heading MEANS (paper plans,
# CHANGELOG). Written without using the app's own helpers, except for the
# fixed cycle anchors, which define WHICH Wednesday/Friday a 2- or 4-week
# cycle starts on.
expected_due <- function(header, d) {
  wd  <- as.integer(format(d, "%u"))                 # 1 = Mon ... 7 = Sun
  dom <- as.integer(format(d, "%d"))
  mon <- as.integer(format(d, "%m"))
  every <- function(anchor, n) {                      # every n days from anchor,
    k <- as.integer(d - anchor)                      # weekend -> next Monday
    if (k < 0) return(FALSE)
    cand <- anchor + (k %/% n) * n
    while (format(cand, "%u") %in% c("6", "7")) cand <- cand + 1
    isTRUE(cand == d)                                # == : dates may be integer- or double-based
  }
  first_weekday_of_month <- function() {             # first Mon-Fri of the month
    f <- as.Date(format(d, "%Y-%m-01"))
    while (format(f, "%u") %in% c("6", "7")) f <- f + 1
    isTRUE(f == d)
  }
  switch(header,
    "Täglich" = , "Täglich (ZL)" = ,
    "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)" = , "Nach jeder Migration:" = TRUE,
    "Wöchentlich" = , "Wöchentlich (Montag)" = , "Montag" = wd == 1,
    "Wöchentlich (Dienstag)" = , "Dienstag" = wd == 2,
    "Wöchentlich (Mittwoch)" = , "Wöchentlich (Mittwoch, TD)" = , "Mittwoch" = wd == 3,
    "Wöchentlich (Donnerstag)" = , "Donnerstag" = wd == 4,
    "Wöchentlich (Freitag)" = , "Wöchentlich (Freitag, ZL)" = , "Freitag" = wd == 5,
    "Samstag" = wd == 6, "Sonntag" = wd == 7,
    "Montag und Donnerstag" = wd %in% c(1, 4),
    "14-tägig" = every(as.Date("2026-09-14"), 14),          # a known 14-taegig Monday
    "14-tägig (Mittwoch)" = every(BIWEEKLY_WED_ANCHOR, 14),
    "Am ersten Dienstag im Monat" = wd == 2 && dom <= 7,
    "Am ersten Freitag im Monat" = wd == 5 && dom <= 7,
    "Monatlich" = , "Monatlich oder alle 2500 Proben" = every(MONTHLY_CYCLE_ANCHOR, 28),
    "Monatlich (Freitag, alle 4 Wochen)"  = every(PHADIA_FRIDAY_ANCHOR, 28),
    "Monatlich (Dienstag, alle 4 Wochen)" = every(ANALYZER_TUESDAY_ANCHOR, 28),
    "Monatlich (Mittwoch, alle 4 Wochen)" = every(COBAS_WEDNESDAY_ANCHOR, 28),
    # CS 1 / CS 2 seit 1.9.1 (CHANGELOG: naechste Termine 25.11. / 12.11.2026)
    # (every() zaehlt nur ab dem Anker -> 10 Zyklen frueher beginnen)
    "Monatlich (Mittwoch, mit Wochenwartung)"   = every(as.Date("2026-11-25") - 280, 28),
    "Monatlich (Donnerstag, mit Wochenwartung)" = every(as.Date("2026-11-12") - 280, 28),
    "Monatlich (Freitag)" = wd == 5 && first_weekday_of_month(),
    "Quartalsweise" = , "Alle 3 Monate oder alle 7500 Proben" =
      mon %in% c(1, 4, 7, 10) && first_weekday_of_month(),
    "Bei Bedarf" = , "Wartung bei Bedarf" = FALSE,
    NA)                                              # NA = heading is not a schedule
}

# Headings that are NOT schedules but labels: device/module names, notes.
# The app shows their tasks every day and never marks them overdue.
NON_SCHEDULE_HEADERS <- c(
  "Cobas u411 (SN 5637) /Schnellteste", "PFA (SN 00398)", "MC1", "Multiplate  (SN 310071)",
  "Arbeitstäglich", "Nach jeder Migration", "Elektrodenaustausch (Wartungspunkt 39)")
