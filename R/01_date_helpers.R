# =============================================================================
# 01_date_helpers.R
# German locale, date formatting, holidays, workday and due-date helpers.
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# =============================================================================



#----------------------- Arbeitsplatz 1 – Hämatologie--------------------------
# "g7 = Hämatologie
# g8 = Hydrasys
# g12 = Sysmex XP300 MVZ Onko Ambulanz
# g13 = Sysmex XP300 MVZ-DEL
# g14 = Sysmex XQ-320 Onko-Ambulanz, Kinderambulanz
# g15 = Sysmex XQ-320 ZL



# set German locale 
suppressWarnings(tryCatch(Sys.setlocale("LC_TIME", "de_DE.UTF-8"), error = function(e) NULL))
suppressWarnings(tryCatch(Sys.setlocale("LC_TIME", "German_Germany.1252"), error = function(e) NULL))

# Reliable German weekday/month names (independent of OS locale).
.DE_WEEKDAYS <- c(Monday="Montag", Tuesday="Dienstag", Wednesday="Mittwoch",
                  Thursday="Donnerstag", Friday="Freitag", Saturday="Samstag",
                  Sunday="Sonntag")
.DE_MONTHS <- c(January="Januar", February="Februar", March="März", April="April",
                May="Mai", June="Juni", July="Juli", August="August",
                September="September", October="Oktober", November="November",
                December="Dezember")

to_german_date_str <- function(s) {
  if (is.null(s) || is.na(s)) return(s)
  for (en in names(.DE_WEEKDAYS)) s <- gsub(en, .DE_WEEKDAYS[[en]], s, fixed = TRUE)
  for (en in names(.DE_MONTHS))   s <- gsub(en, .DE_MONTHS[[en]],   s, fixed = TRUE)
  s
}

# Format a Date as "Wochentag, dd. Monat YYYY" in German.
format_de_date <- function(d = Sys.Date(), with_weekday = TRUE) {
  d <- as.Date(d)
  fmt <- if (with_weekday) "%A, %d. %B %Y" else "%d. %B %Y"
  to_german_date_str(format(d, fmt))
}

# Format a POSIXct as "dd.mm.YYYY HH:MM" (German style, 24h).
format_de_datetime <- function(t, tz = "Europe/Berlin") {
  if (is.null(t) || (length(t) == 1 && is.na(t))) return("")
  format(as.POSIXct(t, tz = tz), "%d.%m.%Y %H:%M")
}

# First working day (Mon-Fri) of the month containing date `d`. Used as the
# canonical reminder date for monthly maintenance tasks: the team gets a clear
# heads-up at the start of the work month without losing the reminder when the
# 1st falls on a weekend.
first_workday_of_month <- function(d = Sys.Date()) {
  first <- as.Date(format(as.Date(d), "%Y-%m-01"))
  # %u (1 = Mon ... 7 = Sun) is locale-independent; weekdays() returns
  # "Samstag" under the German LC_TIME the app sets, so the old English
  # comparison never matched and weekends were not skipped.
  while (format(first, "%u") %in% c("6", "7")) first <- first + 1
  first
}
is_first_workday_of_month <- function(d = Sys.Date()) {
  # == instead of identical(): dates from seq() are integer-based in R >= 4.5
  # and identical() then reports "different" for the same day.
  isTRUE(as.Date(d) == first_workday_of_month(d))
}
# First working day of the current quarter (Jan/Apr/Jul/Oct).
is_first_workday_of_quarter <- function(d = Sys.Date()) {
  d <- as.Date(d)
  m <- as.integer(format(d, "%m"))
  if (!(m %in% c(1, 4, 7, 10))) return(FALSE)
  is_first_workday_of_month(d)
}

# ---- "Am ersten Dienstag/Freitag im Monat" -----------------------------------
# Rueckmeldung aus dem Labor (Optilite): die monatliche Wartung laeuft am
# ERSTEN FREITAG des Kalendermonats. Diese Rubriken waren bisher 28-Tage-Zyklen
# und landeten deshalb nicht auf dem echten ersten Dienstag/Freitag.
# iso_wday: 1 = Montag ... 5 = Freitag (format(d, "%u")).
is_first_weekday_of_month <- function(d = Sys.Date(), iso_wday) {
  d <- as.Date(d)
  if (is.na(d)) return(FALSE)
  as.integer(format(d, "%u")) == iso_wday && as.integer(format(d, "%d")) <= 7L
}
# Next first-<weekday>-of-month on or after `d`.
next_first_weekday_of_month <- function(d = Sys.Date(), iso_wday) {
  d <- as.Date(d)
  for (i in 0:40) if (is_first_weekday_of_month(d + i, iso_wday)) return(d + i)
  as.Date(NA)
}

# ---- 28-day cycle reminders ------------------------------------------------
# Some "Monatlich" / "Am ersten Dienstag im Monat" tasks use a fixed 28-day
# cadence rather than calendar-month start, so the next reminder is always
# exactly 4 weeks after the previous one. The reminder fires on the cycle's
# due date, sliding forward to the next working day if it lands on a weekend.
MONTHLY_CYCLE_ANCHOR  <- as.Date("2024-01-01")  # Monday – baseline for Monatlich
TUESDAY_CYCLE_ANCHOR  <- as.Date("2024-01-02")  # Tuesday – baseline for "Am ersten Dienstag im Monat"
FRIDAY_CYCLE_ANCHOR   <- as.Date("2024-01-05")  # Friday – baseline for "Am ersten Freitag im Monat"
# Device-specific 4-week (28-day) maintenance anchors, aligned to a real
# known due date so the cadence lands on the right weekday/phase:
#   Phadia 250 (g10): monthly maint. every 4 weeks on a FRIDAY, next 11.09.2026
#   Euroimmun Analyzer I (g2): every 4 weeks on a TUESDAY, last was 01.09.2026
PHADIA_FRIDAY_ANCHOR   <- as.Date("2026-09-11")
ANALYZER_TUESDAY_ANCHOR <- as.Date("2026-09-01")
# COBAS Pro I/II (g4, g5): the 4-week block "Monatlich (Mittwoch, alle 4
# Wochen)" is performed on a WEDNESDAY; 09.09.2026 is a confirmed due date.
COBAS_WEDNESDAY_ANCHOR <- as.Date("2026-09-09")
# CS 1 (g6) / CS 2 (g16): die monatliche Wartung laeuft alle 4 Wochen am Tag
# der Wochenwartung, damit beide am selben Tag erscheinen (Rueckmeldung
# Gerinnungsplatz 11/2026): CS 1 mittwochs, naechster Termin 25.11.2026;
# CS 2 donnerstags, naechster Termin 12.11.2026. Anker 40 Zyklen frueher,
# damit auch zurueckliegende Monate in der Monatsuebersicht stimmen.
CS1_MONTHLY_ANCHOR <- as.Date("2026-11-25") - 40L * 28L
CS2_MONTHLY_ANCHOR <- as.Date("2026-11-12") - 40L * 28L

is_due_28day_cycle <- function(d = Sys.Date(), anchor) {
  d <- as.Date(d); anchor <- as.Date(anchor)
  if (is.na(d) || is.na(anchor) || d < anchor) return(FALSE)
  cycle_due <- anchor + (as.integer(d - anchor) %/% 28L) * 28L
  shifted <- cycle_due
  while (format(shifted, "%u") %in% c("6", "7")) shifted <- shifted + 1L   # locale-independent
  isTRUE(d == shifted)   # not identical(): integer- vs double-based dates (R >= 4.5)
}

# Next due date in a 28-day cycle (>= today, weekend slid forward to Mon).
next_28day_due <- function(d = Sys.Date(), anchor) {
  d <- as.Date(d); anchor <- as.Date(anchor)
  if (is.na(d) || is.na(anchor)) return(NA)
  k <- if (d <= anchor) 0L else as.integer(d - anchor) %/% 28L
  repeat {
    cand <- anchor + k * 28L
    while (format(cand, "%u") %in% c("6", "7")) cand <- cand + 1L   # locale-independent
    if (cand >= d) return(cand)
    k <- k + 1L
  }
}

# Next Monday on or after `d`.
next_monday <- function(d = Sys.Date()) {
  d <- as.Date(d)
  off <- (1L - as.integer(format(d, "%u"))) %% 7L
  d + off
}

# Format a Date as short German "Mo, 03.06." (weekday + dd.mm.).
format_de_short <- function(d) {
  d <- as.Date(d)
  if (is.na(d)) return("")
  # Use ISO weekday number (1=Mon..7=Sun) so we don't depend on locale.
  iso <- as.integer(format(d, "%u"))
  wd_short <- c("Mo","Di","Mi","Do","Fr","Sa","So")[iso]
  if (is.na(wd_short)) wd_short <- ""
  sprintf("%s, %s", wd_short, format(d, "%d.%m."))
}

# Bi-weekly schedules count strictly every 14 days from a fixed date. They
# used to follow even/odd ISO weeks, which breaks in years with 53 weeks
# (2026): KW 53 and KW 1 are both odd, so the task came up on 30.12.2026 AND
# 06.01.2027. The anchors below are due dates of the old rule, so every date
# up to the end of 2026 stays the same.
BIWEEKLY_MONDAY_ANCHOR    <- as.Date("2026-09-14")   # Monday, KW 38
BIWEEKLY_WEDNESDAY_ANCHOR <- as.Date("2026-09-09")   # Wednesday, KW 37

# Bi-weekly Monday ("14-tägig").
is_biweekly_monday <- function(d = Sys.Date()) {
  d <- as.Date(d)
  if (is.na(d) || format(d, "%u") != "1") return(FALSE)   # Monday, locale-independent
  as.integer(d - BIWEEKLY_MONDAY_ANCHOR) %% 14L == 0L
}

# Bi-weekly Wednesday (COBAS Pro I/II "14-tägig (Mittwoch)"): 09.09.2026,
# 23.09.2026, ... every 14 days.
is_biweekly_wednesday <- function(d = Sys.Date()) {
  d <- as.Date(d)
  if (is.na(d) || format(d, "%u") != "3") return(FALSE)
  as.integer(d - BIWEEKLY_WEDNESDAY_ANCHOR) %% 14L == 0L
}

# Next bi-weekly Wednesday on or after `d`.
next_biweekly_wednesday <- function(d = Sys.Date()) {
  d <- as.Date(d)
  if (is.na(d)) return(as.Date(NA))
  cand <- next_wednesday(d)
  if (is_biweekly_wednesday(cand)) cand else cand + 7L
}

# Most recent working day (Mon-Fri) strictly before `d`. If today is Monday,
# returns the previous Friday so the "Vortagsaufgaben" banner skips weekends
# rather than nagging about Sunday daily tasks that were never expected.
previous_workday <- function(d = Sys.Date()) {
  d <- as.Date(d) - 1L
  # Locale-independent: %u gives 1=Mon..7=Sun.
  while (as.integer(format(d, "%u")) >= 6L) d <- d - 1L
  d
}

# ---- German public holidays (Berlin / federal) ------------------------------
# Easter Sunday via Gauss/Meeus algorithm; rest derived from it. Covers the
# fixed dates and the Easter-relative dates that affect lab operations.
easter_sunday <- function(year) {
  a <- year %% 19L
  b <- year %/% 100L
  c <- year %% 100L
  d <- b %/% 4L
  e <- b %% 4L
  f <- (b + 8L) %/% 25L
  g <- (b - f + 1L) %/% 3L
  h <- (19L*a + b - d - g + 15L) %% 30L
  i <- c %/% 4L
  k <- c %% 4L
  l <- (32L + 2L*e + 2L*i - h - k) %% 7L
  m <- (a + 11L*h + 22L*l) %/% 451L
  month <- (h + l - 7L*m + 114L) %/% 31L
  day   <- ((h + l - 7L*m + 114L) %% 31L) + 1L
  as.Date(sprintf("%04d-%02d-%02d", year, month, day))
}
de_holidays_for_year <- function(year) {
  year <- as.integer(year)
  es   <- easter_sunday(year)
  c(
    as.Date(sprintf("%04d-01-01", year)),  # Neujahr
    es - 2L,                                # Karfreitag
    es + 1L,                                # Ostermontag
    as.Date(sprintf("%04d-05-01", year)),  # Tag der Arbeit
    es + 39L,                               # Christi Himmelfahrt
    es + 50L,                               # Pfingstmontag
    as.Date(sprintf("%04d-10-03", year)),  # Tag der Deutschen Einheit
    as.Date(sprintf("%04d-10-31", year)),  # Reformationstag (Niedersachsen)
    as.Date(sprintf("%04d-12-25", year)),  # 1. Weihnachtstag
    as.Date(sprintf("%04d-12-26", year))   # 2. Weihnachtstag
  )
}
is_de_holiday <- function(d) {
  d <- as.Date(d)
  if (length(d) == 0L || any(is.na(d))) return(rep(FALSE, length(d)))
  yrs <- unique(as.integer(format(d, "%Y")))
  hols <- do.call(c, lapply(yrs, de_holidays_for_year))
  d %in% hols
}
is_workday <- function(d) {
  d <- as.Date(d)
  iso <- as.integer(format(d, "%u"))
  !is.na(iso) & iso < 6L & !is_de_holiday(d)
}

# Slide a date forward to the next working day if it falls on a weekend or
# public holiday. Used so a Wednesday reminder is moved to the next Thursday
# (or further) when Wednesday is a holiday like 25.12. or 01.05.
shift_to_next_workday <- function(d) {
  d <- as.Date(d)
  while (!is_workday(d)) d <- d + 1L
  d
}

# Wednesday on or after `d` (ISO Wednesday = 3). Holiday/weekend handling is
# applied by the caller via shift_to_next_workday() so the helper itself stays
# pure.
next_wednesday <- function(d = Sys.Date()) {
  d <- as.Date(d)
  off <- (3L - as.integer(format(d, "%u"))) %% 7L
  d + off
}

# Thursday on or after `d` (ISO Thursday = 4).
next_thursday <- function(d = Sys.Date()) {
  d <- as.Date(d)
  off <- (4L - as.integer(format(d, "%u"))) %% 7L
  d + off
}

# Wednesday in the calendar month of `d`, shifted to the next workday if it
# falls on a public holiday. By default we use the FIRST Wednesday of that
# month, which is the canonical reminder day.
wednesday_of_month <- function(d, which = 1L) {
  d  <- as.Date(d)
  m1 <- as.Date(format(d, "%Y-%m-01"))
  w  <- next_wednesday(m1) + (as.integer(which) - 1L) * 7L
  shift_to_next_workday(w)
}
