# =============================================================================
# check_demo_db.R -- prueft die Datenbank der Wartungsplan-Demo (NUR LESEN).
#
# Auf kc01, als der Benutzer, unter dem Shiny laeuft (meist "shiny"):
#
#   sudo -u shiny Rscript /srv/shiny-server/wartungsplandemo/tools/check_demo_db.R
#
# Optional den Pfad zur .Renviron angeben:
#   sudo -u shiny Rscript /srv/shiny-server/wartungsplandemo/tools/check_demo_db.R /pfad/.Renviron
#
# Sucht die Zugangsdaten wie die Demo-App (R/08_demo.R):
#   1. angegebene Datei, 2. .Renviron im Demo-Ordner, 3. ~/.Renviron
# und verbindet sich genauso (Demo_DB_HOST/PORT, sslmode). Das Passwort wird
# NIE ausgegeben. Es wird nichts geschrieben (Sitzung ist schreibgeschuetzt).
# =============================================================================
ok   <- function(...) cat("  ✓", ..., "\n")
bad  <- function(...) cat("  ✗", ..., "\n")
info <- function(...) cat("   ", ..., "\n")
problems <- 0L
fail <- function(...) { bad(...); problems <<- problems + 1L }

cat("\n== 1. Zugangsdaten (.Renviron) ==\n")
args <- commandArgs(trailingOnly = TRUE)
cands <- c(args[1],
           "/srv/shiny-server/wartungsplandemo/.Renviron",
           path.expand("~/.Renviron"))
cands <- cands[!is.na(cands) & nzchar(cands)]
vars <- c("NAME", "HOST", "PORT", "USER", "PASSWORD")
used <- NA_character_
for (f in cands) {
  if (!file.exists(f)) { info("nicht vorhanden:", f); next }
  if (file.access(f, 4) != 0) { fail("vorhanden, aber nicht lesbar (Rechte?):", f); next }
  lines <- readLines(f, warn = FALSE)
  if (any(grepl("^\\s*(Demo|DEMO)_DB_NAME\\s*=", lines))) { used <- f; break }
  info("vorhanden, aber ohne Demo_DB_NAME:", f)
}
if (is.na(used)) {
  fail("Keine Datei mit Demo_DB_* gefunden. Die Demo kann so nicht starten.")
  quit(status = 1)
}
ok("verwendet:", used)
mode <- tryCatch(format(file.info(used)$mode), error = function(e) "?")
if (mode %in% c("600", "400")) ok("Dateirechte", mode) else
  info("Dateirechte", mode, "-- empfohlen: chmod 600 (nur der Shiny-Benutzer darf lesen)")

raw <- readLines(used, warn = FALSE)
if (any(grepl("\r$", raw))) fail("Datei hat Windows-Zeilenenden (\\r). Abhilfe: sed -i 's/\\r$//'", used)
get_raw <- function(v) {
  l <- grep(paste0("^\\s*(Demo|DEMO)_DB_", v, "\\s*="), raw, value = TRUE)
  if (!length(l)) return(NA_character_)
  sub("^[^=]*=", "", l[length(l)])
}
for (v in vars) {
  x <- get_raw(v)
  if (is.na(x) || !nzchar(trimws(x))) { if (v != "PORT") fail(paste0("Demo_DB_", v, " fehlt")); next }
  shown <- if (v == "PASSWORD") sprintf("gesetzt (%d Zeichen, nicht angezeigt)", nchar(trimws(x))) else trimws(x)
  ok(sprintf("Demo_DB_%-8s %s", v, shown))
  if (!identical(x, trimws(x))) fail(paste0("Demo_DB_", v, " hat Leerzeichen oder \\r am Anfang/Ende -- bitte entfernen"))
  if (v == "PASSWORD" && grepl("^[\"'].*[\"']$", trimws(x)))
    info("  Passwort steht in Anfuehrungszeichen -- R entfernt sie, das ist in Ordnung.")
  if (v == "PASSWORD" && grepl("[$#]", x))
    fail("  Passwort enthaelt $ oder # -- R liest es in .Renviron anders als getippt.")
}
if (any(grepl("^\\s*DB_NAME\\s*=", raw)))
  info("Hinweis: die Datei enthaelt auch DB_* (Produktion). Die Demo ignoriert sie, besser getrennt halten.")

readRenviron(used)
env <- function(v, d = "") { x <- trimws(Sys.getenv(paste0("Demo_DB_", v))); if (nzchar(x)) x else d }
if (!grepl("_demo$", env("NAME"))) fail("Demo_DB_NAME endet nicht auf _demo -- die Demo verweigert diese Datenbank.")

cat("\n== 2. Verbindung (wie die Demo-App) ==\n")
suppressMessages({ library(DBI); library(RPostgres) })
info(sprintf("Ziel: %s@%s:%s / %s", env("USER"), env("HOST"), env("PORT", "5433"), env("NAME")))
con <- tryCatch(dbConnect(Postgres(), dbname = env("NAME"), host = env("HOST"),
                          port = as.integer(env("PORT", "5433")), user = env("USER"),
                          password = env("PASSWORD"), sslmode = env("SSLMODE", "disable"),
                          connect_timeout = 10),
                error = function(e) e)
if (inherits(con, "error")) {
  msg <- conditionMessage(con)
  fail("Verbindung fehlgeschlagen:", msg)
  if (grepl("password authentication failed", msg))
    info("=> Passwort (oder Benutzername) stimmt nicht mit der Datenbank ueberein.")
  else if (grepl("does not exist", msg))
    info("=> Datenbank oder Benutzer gibt es nicht (create_databases.sh ausfuehren).")
  else if (grepl("refused|timeout|could not", msg))
    info("=> Datenbankserver nicht erreichbar: laeuft der Container? docker ps | grep postgres")
  cat("\nERGEBNIS: NICHT in Ordnung\n"); quit(status = 1)
}
on.exit(dbDisconnect(con))
invisible(dbExecute(con, "SET SESSION CHARACTERISTICS AS TRANSACTION READ ONLY"))
ok("Verbunden -- Passwort ist richtig.")
q <- function(sql) tryCatch(dbGetQuery(con, sql), error = function(e) NULL)
me <- q("SELECT current_user AS u, current_database() AS db, version() AS v,
                (SELECT rolsuper FROM pg_roles WHERE rolname = current_user) AS su")
info("Benutzer:", me$u, "| Datenbank:", me$db)
info(sub(" on .*", "", me$v))
if (isTRUE(me$su)) fail("Benutzer ist SUPERUSER -- die Demo startet so nicht (und darf es nicht).") else ok("kein Superuser")
other <- q("SELECT datname FROM pg_database WHERE datallowconn AND datname <> current_database()
             AND datname NOT IN ('postgres','template0','template1')
             AND has_database_privilege(current_user, datname, 'CONNECT')")$datname
if (length(other)) fail("darf sich auch verbinden mit:", paste(other, collapse = ", "),
                        "(REVOKE CONNECT ON DATABASE <name> FROM PUBLIC;)") else ok("kein Zugriff auf andere Datenbanken")

cat("\n== 3. Inhalt / wird die Datenbank benutzt? ==\n")
tabs <- q("SELECT tablename FROM pg_tables WHERE schemaname = 'public' ORDER BY 1")$tablename
if (!length(tabs)) {
  info("Noch keine Tabellen -- die Demo legt sie beim ersten Aufruf an. Einmal die Demo im Browser oeffnen.")
} else {
  ok(length(tabs), "Tabellen")
  foreign <- q("SELECT tableowner, count(*) AS n FROM pg_tables WHERE schemaname = 'public'
                 AND tableowner <> current_user GROUP BY 1")
  if (is.data.frame(foreign) && nrow(foreign))
    fail("Tabellen gehoeren nicht dem Demo-Benutzer:", paste0(foreign$tableowner, " (", foreign$n, ")", collapse = ", "),
         "-- das taegliche Zuruecksetzen (DROP TABLE) schlaegt dann fehl.")
  else ok("alle Tabellen gehoeren dem Demo-Benutzer (Zuruecksetzen moeglich)")
  if ("demo_meta" %in% tabs) {
    lr <- q("SELECT value FROM demo_meta WHERE key = 'last_reset'")$value
    if (length(lr)) {
      d <- as.Date(substr(lr[1], 1, 10)); age <- as.integer(Sys.Date() - d)
      if (age <= 1) ok("letztes Zuruecksetzen:", format(d, "%d.%m.%Y")) else
        info("letztes Zuruecksetzen:", format(d, "%d.%m.%Y"), sprintf("(vor %d Tagen -- seitdem niemand die Demo geoeffnet?)", age))
    }
  } else fail("Tabelle demo_meta fehlt -- die Demo hat diese Datenbank nie eingerichtet.")
  for (t in intersect(c("devices", "device_cell_status", "device_task_remark", "app_users", "app_audit_log"), tabs)) {
    n <- q(paste("SELECT count(*) AS n FROM", dbQuoteIdentifier(con, t)))$n
    info(sprintf("%-22s %s Zeilen", t, format(n, big.mark = ".")))
  }
  last <- if ("device_cell_status" %in% tabs) q("SELECT max(updated_at) AS t FROM device_cell_status")$t
  if (length(last) && !is.na(last)) info("juengster Eintrag:", format(last, "%d.%m.%Y %H:%M"))
}
act <- q("SELECT count(*) AS n FROM pg_stat_activity WHERE datname = current_database() AND pid <> pg_backend_pid()")$n
info("andere offene Verbindungen gerade:", act, if (isTRUE(act > 0)) "(die Demo-App ist verbunden)" else "")

cat("\nERGEBNIS:", if (problems == 0) "in Ordnung\n" else sprintf("%d Problem(e), siehe ✗ oben\n", problems))
quit(status = if (problems == 0) 0 else 1)
