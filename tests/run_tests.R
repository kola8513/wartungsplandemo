# =============================================================================
# Alle Tests ausfuehren -- ohne Datenbank, ohne Internet.
#
# RStudio:   source("tests/run_tests.R")      (Arbeitsverzeichnis = wartungsplandemo)
#            oder Datei oeffnen und oben rechts auf "Source" klicken
# Terminal:  Rscript tests/run_tests.R
#
# Geprueft wird der Code der echten App (R/00 ... R/07 und die Faelligkeits-
# Logik aus app.R). Nach einer Aenderung an ../wartungsplan/app.R zuerst
# "Rscript make_demo.R" ausfuehren, damit die Tests den neuen Stand pruefen.
# Ergebnis: Bildschirm + Datei tests/testergebnis_JJJJ-MM-TT.txt
# =============================================================================

# Arbeitsverzeichnis: Projektordner (mit app.R)
here <- tryCatch(dirname(normalizePath(sys.frame(1)$ofile)), error = function(e) NULL)
if (!is.null(here) && basename(here) == "tests") setwd(dirname(here))
if (!file.exists("app.R") && file.exists("../app.R")) setwd("..")
stopifnot("Bitte im Ordner wartungsplandemo starten" = file.exists("tests/testthat"))

suppressPackageStartupMessages(library(testthat))
options(width = 140)
cat("Wartungsplan -- Tests vom", format(Sys.time(), "%d.%m.%Y %H:%M"), "\n")
cat("App-Stand:", sub('.*"(.*)".*', "\\1", grep("^APP_VERSION <-", readLines("R/00_config.R", encoding = "UTF-8"), value = TRUE)[1]), "\n\n")

res <- suppressMessages(as.data.frame(test_dir("tests/testthat", reporter = "summary", stop_on_failure = FALSE)))

namen <- c(
  "test-config.R"           = "Konfiguration, Version, Release-Historie",
  "test-date-helpers.R"     = "Datum, Feiertage, Arbeitstage, Zyklen",
  "test-theme.R"            = "Farben / Design",
  "test-database-helpers.R" = "Datenbank-Hilfsfunktionen",
  "test-device-templates.R" = "Geraete-Vorlagen (alle Geraete)",
  "test-data-db.R"          = "Eintraege, Bemerkungen, Aenderungsprotokoll",
  "test-task-helpers.R"     = "Aufgaben-Hilfsfunktionen",
  "test-pdf-helpers.R"      = "PDF-Export",
  "test-table-helpers.R"    = "Monatsuebersicht (Tabelle)",
  "test-schedules.R"        = "Faelligkeiten aller Geraete (2 Jahre, jeder Tag)",
  "test-demo-seed.R"        = "Demo: synthetische Daten",
  "test-db-connection.R"    = "Testdatenbank (nur mit APP_ENV=test)",
  "test-environment.R"      = "APP_ENV/DEMO_MODE (geplant)")
a <- aggregate(cbind(Pruefungen = nb, Fehler = failed + as.integer(error),
                     uebersprungen = as.integer(skipped)) ~ file, data = res, FUN = sum)
a$Bereich <- ifelse(a$file %in% names(namen), namen[a$file], a$file)
a$Ergebnis <- ifelse(a$Fehler > 0, "FEHLER", ifelse(a$uebersprungen == a$Pruefungen, "uebersprungen", "OK"))
tab <- a[, c("Bereich", "Pruefungen", "Fehler", "Ergebnis")]

out <- c(capture.output(print(tab, row.names = FALSE)), "",
         sprintf("GESAMT: %d Pruefungen, %d Fehler -> %s", sum(a$Pruefungen), sum(a$Fehler),
                 if (sum(a$Fehler) == 0) "ALLES IN ORDNUNG" else "BITTE FEHLER PRUEFEN"))
cat("\n", out, sep = "\n")
f <- file.path("tests", sprintf("testergebnis_%s.txt", format(Sys.Date())))
writeLines(c(sprintf("Wartungsplan -- Tests vom %s", format(Sys.time(), "%d.%m.%Y %H:%M")), "", out), f, useBytes = TRUE)
cat("\nGespeichert in:", f, "\n")
# Fuer GitHub Actions / Kommandozeile: bei Fehlern mit Status 1 beenden,
# damit der CI-Lauf rot wird. In RStudio (interaktiv) nur das Ergebnis.
if (!interactive() && sum(a$Fehler) > 0) quit(status = 1)
invisible(sum(a$Fehler) == 0)
