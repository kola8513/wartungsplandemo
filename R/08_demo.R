# =============================================================================
# 08_demo.R
# Demo-Schicht: oeffentliche Vorschau ohne Anmeldung.
#
#   1. Datenbank-Schutz: Zugangsdaten nur aus Demo_DB_* in der ~/.Renviron
#      des Shiny-Benutzers (nicht im App-Ordner). Die Demo startet nur, wenn
#      der Datenbankname auf _demo endet und kein Superuser verbunden ist.
#   2. Taegliches Zuruecksetzen mit frischen Beispieldaten (Vormonat +
#      aktueller Monat bis heute).
#   3. Fiktive Benutzer statt der echten Admin-Kuerzel.
# =============================================================================

DEMO_MODE  <- TRUE
DEMO_USER  <- "demo"                                   # Auto-Login (Admin)
DEMO_STAFF <- c("abe", "kmu", "lsc", "tno", "jwe")     # fiktive Kuerzel

# Dokumentation im Hilfe-Menue "?": Anleitung fuer Leserinnen und Leser statt
# des internen Laborhandbuchs (Quellen: docs/anleitung/, Bau: tools/build_guide.R).
# Muss vor dem UI gesetzt werden; ueberschreibt den Wert aus R/00_config.R.
WP_DOC_PDF    <- "wartungsplan-demo-anleitung.pdf"
WP_DOC_PDF_EN <- "wartungsplan-demo-guide-en.pdf"

# Anmeldeseite nie zeigen (sonst blitzt sie kurz auf, bis die Sitzung steht).
# Benutzerverwaltung ausblenden: die oeffentliche Demo hat keine
# Benutzer- und Passwortverwaltung (R/09 leitet die Seite zusaetzlich um).
# Wird in app.R auf `ui` angewendet.
demo_wrap_ui <- function(ui) {
  tagList(tags$head(tags$style(HTML(paste(
    '[data-display-if="!output.is_authed"] { display: none !important; }',
    '.wp-nav [data-goto="admin"] { display: none !important; }')))), ui)
}

# ---- 1. Datenbank-Schutz -----------------------------------------------------
# Dieser Ordner ist IMMER die Demo. APP_ENV wird fest gesetzt und nicht aus
# der ~/.Renviron gelesen, die sich alle Apps des Servers teilen.
APP_ENV <- "demo"
is_production <- function() FALSE
is_demo_mode  <- function() TRUE

# Zugangsdaten: NUR Demo_DB_* (oder DEMO_DB_*) -- nie die DB_*-Variablen der
# Produktion. Liegt im App-Ordner eine .Renviron, liest R beim Start nur diese
# und nicht die ~/.Renviron; fehlen die Demo-Variablen, wird die ~/.Renviron
# des Benutzers, unter dem Shiny die App ausfuehrt, deshalb nachgeladen.
demo_home_renviron <- function() path.expand("~/.Renviron")
if (!any(nzchar(Sys.getenv(c("Demo_DB_NAME", "DEMO_DB_NAME")))) &&
    file.exists(demo_home_renviron()))
  readRenviron(demo_home_renviron())

# Die Zugangsdaten der Produktion (DB_*) stehen in derselben ~/.Renviron,
# werden von der Demo aber nie gebraucht -> sofort aus dem Prozess entfernen,
# damit sie in der oeffentlichen App nirgends im Speicher liegen.
Sys.unsetenv(c("DB_NAME", "DB_HOST", "DB_PORT", "DB_USER", "DB_PASSWORD", "DB_SSLMODE"))
# Ebenso die der Test-App (Test_DB_*, seit 1.9.1; auf dem PC in der ~/.Renviron).
Sys.unsetenv(paste0("Test_DB_", c("NAME", "HOST", "PORT", "USER", "PASSWORD", "SSLMODE")))
# Lab-Einstellungen (seit 1.12.0) gehoeren nur zu Test und Produktion: echte
# Ansprechpersonen, Admin-Kuerzel und Layout-Berechtigte. Die oeffentliche Demo
# zeigt stattdessen die neutrale Formulierung und legt keine echten Admins an,
# auch wenn die Zeilen irgendwo in einer .Renviron stehen.
Sys.unsetenv(c("WP_ADMIN_CONTACT", "WP_SEED_ADMINS", "WP_LAYOUT_EDITORS"))
# R/03 berechnet APP_IS_TEST beim Laden (zeigt "TESTUMGEBUNG"); die Demo ist nie Test.
APP_IS_TEST <- FALSE
db_env_prefix <- function() "Demo_"
# 1.13.0: Logo / Geraetebild hochladen. In der oeffentlichen Demo nur in der
# eigenen Browser-Sitzung anzeigen, nichts speichern (keine Uploads auf dem Server).
IMAGE_SESSION_ONLY <- TRUE

db_env <- function(var, default = "") {
  for (p in c("Demo_", "DEMO_")) {
    val <- Sys.getenv(paste0(p, var))
    if (nzchar(val)) return(val)
  }
  default
}

# Ersetzt check_db_env() und pg_connect_new() aus R/03_database.R (dort lesen
# sie DB_*). pg_con() ruft pg_connect_new() erst zur Laufzeit auf und nutzt
# deshalb diese Fassungen.
check_db_env <- function() {
  # Eigene feste Liste (Basisnamen ohne Praefix), damit Aenderungen an
  # DB_REQUIRED_VARS in R/03_database.R hier nichts verschieben.
  required <- c("DB_NAME", "DB_HOST", "DB_USER", "DB_PASSWORD")
  missing <- required[!nzchar(vapply(required, db_env, ""))]
  if (length(missing)) {
    f <- demo_home_renviron()
    stop("Demo-Datenbank nicht konfiguriert: ",
         paste0("Demo_", missing, collapse = ", "), " fehlt.\n",
         "Die App laeuft als Benutzer '", Sys.info()[["user"]], "' und liest ", f,
         if (file.exists(f)) " (vorhanden)" else " (existiert NICHT)", ".\n",
         "Gefundene Demo-Variablen: ",
         { have <- grep("^(Demo|DEMO)_DB_", names(Sys.getenv()), value = TRUE)
           if (length(have)) paste(have, collapse = ", ") else "keine" }, "\n",
         "Nach dem Aendern der .Renviron R neu starten (RStudio: Session > Restart R).\n",
         if (file.exists(".Renviron"))
           paste0("Hinweis: Im App-Ordner liegt eine .Renviron (",
                  normalizePath(".Renviron"), ") -- bitte loeschen.\n"),
         "Bitte in ", f, " setzen (nicht im App-Ordner):\n",
         "  Demo_DB_NAME=wartungsplan_demo\n  Demo_DB_HOST=localhost\n",
         "  Demo_DB_PORT=5433\n  Demo_DB_USER=...\n  Demo_DB_PASSWORD=...\n",
         "Danach den Shiny-Dienst neu starten.", call. = FALSE)
  }
  if (!grepl("_demo$", db_env("DB_NAME")))
    stop("Die Demo verweigert die Datenbank '", db_env("DB_NAME"),
         "': der Name muss auf _demo enden (z. B. wartungsplan_demo).", call. = FALSE)
  invisible(TRUE)
}

pg_connect_new <- function() {
  check_db_env()
  con <- DBI::dbConnect(
    RPostgres::Postgres(),
    dbname   = db_env("DB_NAME"),
    host     = db_env("DB_HOST"),
    port     = as.integer(db_env("DB_PORT", "5433")),
    user     = db_env("DB_USER"),
    password = db_env("DB_PASSWORD"),
    sslmode  = db_env("DB_SSLMODE", "disable")
  )
  DBI::dbExecute(con, "SET timezone = 'Europe/Berlin'")
  con
}

check_db_env()

demo_claim_database <- function() {
  con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)

  # Die oeffentliche Demo darf nie als Superuser (z. B. "postgres") laufen --
  # sonst koennte sie auch die Produktionsdatenbank lesen oder aendern.
  me <- DBI::dbGetQuery(con,
    "SELECT current_user AS u, rolsuper FROM pg_roles WHERE rolname = current_user")
  if (isTRUE(me$rolsuper[1]))
    stop("Die Demo ist als Superuser '", me$u[1], "' verbunden. Bitte einen ",
         "eigenen Benutzer ohne Sonderrechte verwenden (siehe DEMO_SETUP.md).",
         call. = FALSE)

  # Hinweis, falls der Demo-Benutzer andere Datenbanken oeffnen darf.
  other <- tryCatch(DBI::dbGetQuery(con, "
    SELECT datname FROM pg_database
     WHERE datallowconn AND datname <> current_database()
       AND datname NOT IN ('postgres', 'template0', 'template1')
       AND has_database_privilege(current_user, datname, 'CONNECT')")$datname,
    error = function(e) character(0))
  if (length(other))
    message("[Demo] WARNUNG: Der Demo-Benutzer darf sich auch mit ",
            paste(other, collapse = ", "), " verbinden. Empfohlen: ",
            "REVOKE CONNECT ON DATABASE <name> FROM PUBLIC; (siehe DEMO_SETUP.md).")

  # Als Demo-Datenbank markieren (demo_meta). Die Demo loescht beim
  # taeglichen Zuruecksetzen ALLE ihre Tabellen -- das ist nur erlaubt, weil
  # der Name auf _demo enden muss und kein Superuser verbunden ist (s. oben).
  DBI::dbExecute(con, "CREATE TABLE IF NOT EXISTS demo_meta (key TEXT PRIMARY KEY, value TEXT)")
  message("[Demo] Verbunden mit Datenbank '", db_env("DB_NAME"), "' als '", me$u[1], "'.")
  invisible(TRUE)
}
demo_claim_database()

# ---- 3. Fiktive Benutzer -----------------------------------------------------
# ensure_schema() legt bei jedem Start die echten Admins an; in der Demo
# werden sie entfernt und durch fiktive Kuerzel ersetzt. Laeuft auch bei
# jedem Sitzungsstart, damit der Demo-Admin selbst dann existiert, wenn ein
# Besucher ihn in der Benutzerverwaltung geloescht hat.
demo_tidy_users <- function(con) {
  # Nur die fiktiven Demo-Benutzer bleiben: alle anderen Konten (frueher von
  # ensure_schema() angelegte echte Admins, von Besuchern angelegte Konten)
  # werden entfernt -- ohne echte Kuerzel im (oeffentlichen) Code.
  DBI::dbExecute(con, paste0("DELETE FROM app_users WHERE username NOT IN (",
    paste(DBI::dbQuoteString(con, c(DEMO_USER, DEMO_STAFF)), collapse = ", "), ")"))
  for (u in DEMO_STAFF)
    DBI::dbExecute(con, "
      INSERT INTO app_users (username, role, must_reset, initials)
      VALUES ($1, 'user', FALSE, $1) ON CONFLICT (username) DO NOTHING",
      params = list(u))
  # Der Demo-Zugang bleibt immer Admin, sonst waeren Funktionen unsichtbar.
  DBI::dbExecute(con, "
    INSERT INTO app_users (username, role, must_reset, initials)
    VALUES ($1, 'admin', FALSE, $1)
    ON CONFLICT (username) DO UPDATE SET role = 'admin'", params = list(DEMO_USER))
  invisible(TRUE)
}

# ---- Beispieldaten (synthetische Daten) -------------------------------------
# Struktur aus dem echten Labor (Geraete, Aufgaben, Rubriken = Geraeteplaene),
# Eintraege frei erfunden. Ablauf und Parameter: docs/DEMO.md.

# Plausibilitaetsparameter (frei gewaehlt, NICHT aus echten Labordaten
# geschaetzt). Anteile je faelliger Aufgabe an einem Arbeitstag.
DEMO_RATES <- list(
  done_past      = 0.95,   # erledigt, vergangene Tage
  done_yesterday = 0.82,   # erledigt, letzter Arbeitstag (Kachel "offen von gestern")
  done_today     = 0.35,   # heute schon erledigt (Rest offen)
  not_done       = 0.015,  # "NE" mit Bemerkung
  no_analyses    = 0.010,  # "Oe" (keine Analysen)
  note_on_done   = 0.02,   # Haken mit kurzer Bemerkung
  open_ne_max    = 2L,     # davon offen (Erinnerungsdialog), nur letzte 7 Tage
  first_hour = 6L, last_hour = 15L)  # Uhrzeit der Eintraege 06:00-15:59

# Bemerkungen passend zur Art der Aufgabe (Rueckmeldung Labor, 17.11.2026:
# "Hohes Probenaufkommen, zeitlich nicht geschafft" bei Kontrollen und
# "Drogentest: positiv" bei der Blutbildkontrolle wirkten unrealistisch).
# Regel: Kontrollen/QC sind Pflicht -> in der Demo nie "NE" oder "Oe", an
# vergangenen Tagen immer erledigt; Bemerkungen nur fachlich plausible
# QC-Vermerke. Reihenfolge der Muster zaehlt (erster Treffer gewinnt).
DEMO_TASK_KINDS <- list(
  validierung = "QC Validation",
  qc          = paste0("^Kontrollen? (\\d|N\\+P|high|low|normal)|Kontrollen Level|Kontrollmessung|",
                       "XN Check|Rotrol|Liquid Control|Drogentest-Kontrolle|> QC|Kontrollmaterial"),
  backup      = "Back-?[Uu]p|Sichern der Datenbank|Datenarchiv|Tagesdaten",
  neustart    = "Herunterfahren|Shutdown|Neustart|ausschalten|initialisieren|Selbsttest|Systemvorbereitung",
  bestellung  = "Bestellung",
  temperatur  = "temperatur",
  reagenz     = "Charge|Verfall|Reagenz|Füllstand|Kalibration|Trigger|Färbereihe|Farblösung|Küvetten auffüllen")

demo_task_kind <- function(task) {
  for (k in names(DEMO_TASK_KINDS))
    if (grepl(DEMO_TASK_KINDS[[k]], task, ignore.case = k == "temperatur")) return(k)
  "wartung"
}

# Bemerkung zu einem Haken
DEMO_NOTE_TEXTS <- list(
  qc = c("Neue Kontrollcharge eingesetzt, Zielwerte hinterlegt.",
         "Level 2 zunächst außerhalb, nach frischem Ansatz im Zielbereich. Patientenwerte erst danach freigegeben.",
         "Kontrolle wiederholt (Luftblase im Röhrchen), Wiederholung im Zielbereich."),
  validierung = c("QC-Werte geprüft und freigegeben, Ambulanz telefonisch informiert.",
                  "Ambulanz zunächst nicht erreicht, Rückruf erfolgt, Werte freigegeben."),
  backup      = c("Sicherung vollständig, USB-Stick im Schrank abgelegt."),
  neustart    = c("Neustart ohne Fehlermeldung.",
                  "Nach Neustart Fehlermeldung, nach zweitem Neustart i. O."),
  bestellung  = c("Bestellung abgeschickt.", "Kontrollmaterial zusätzlich mitbestellt."),
  temperatur  = c("Alle Temperaturen im Sollbereich."),
  reagenz     = c("Neue Reagenzcharge geladen, Kalibration i. O.",
                  "Charge läuft Ende des Monats ab, Nachschub bestellt."),
  wartung     = c("Stärker verschmutzt, gründlich gereinigt.",
                  "Reinigungslösung neu angesetzt.",
                  "Ohne Auffälligkeiten."))

# Grund bei "Nicht erledigt" (NE). Kontrollen/QC haben bewusst keinen Eintrag.
DEMO_NE_TEXTS <- list(
  backup     = c("USB-Stick defekt, Sicherung am Folgetag mit neuem Stick nachgeholt."),
  neustart   = c("Notfallproben liefen noch, Neustart auf den Folgetag verschoben."),
  bestellung = c("Bestellsystem nicht erreichbar, am Folgetag bestellt."),
  reagenz    = c("Neue Charge noch nicht geliefert, wird nach Lieferung erledigt."),
  wartung    = c("Gerät wegen Störung außer Betrieb, Service ist informiert. Wird nach der Reparatur nachgeholt.",
                 "Wartung wegen Technikereinsatz verschoben, am Folgetag nachgeholt."))
DEMO_NO_SKIP_KINDS <- c("qc", "validierung", "temperatur")   # nie NE / Oe, immer erledigt
demo_pick <- function(texts, kind) { x <- texts[[kind]]; if (length(x)) sample(x, 1) else NA_character_ }
DEMO_DAILY_HEADERS <- c("Täglich", "Täglich (ZL)",
                        "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)")

# Faelligkeitslogik der App selbst: is_header_due_on() und
# schedule_header_of_rows() stehen in server() in app.R und werden von dort
# UNVERAENDERT geladen -- so landen die Beispiel-Haken genau an den Tagen,
# die die App als faellig markiert (gleiches Verfahren wie in den Tests).
.demo_sched <- new.env(parent = emptyenv())
demo_app_schedule <- function(app_file = "app.R", parent = globalenv()) {
  if (!is.null(.demo_sched$env)) return(.demo_sched$env)
  wanted <- c("is_header_due_on", "schedule_header_of_rows")
  env <- new.env(parent = parent)
  exprs <- parse(app_file, encoding = "UTF-8", keep.source = FALSE)
  srv <- Find(function(e) is.call(e) && identical(e[[1]], as.name("<-")) &&
                identical(e[[2]], as.name("server")), as.list(exprs))
  if (is.null(srv)) stop("server() nicht in ", app_file, " gefunden")
  for (e in as.list(srv[[3]][[3]])[-1])
    if (is.call(e) && identical(e[[1]], as.name("<-")) && is.name(e[[2]]) &&
        as.character(e[[2]]) %in% wanted) eval(e, env)
  if (!all(wanted %in% ls(env))) stop("Faelligkeitslogik nicht in server() gefunden")
  .demo_sched$env <- env
  env
}

# Naechste Ueberschrift ueber jeder Zeile (auch Nicht-Zeitplaene wie
# "Arbeitstaeglich"), fuer Aufgaben ohne echten Zeitplan.
demo_raw_headers <- function(hdr) {
  out <- character(length(hdr)); cur <- ""
  for (i in seq_along(hdr)) { if (nzchar(hdr[i])) cur <- hdr[i] else out[i] <- cur }
  out
}

.demo_ts <- function(d, now) {
  t <- as.POSIXct(paste(format(d), sprintf("%02d:%02d:00",
                    sample(DEMO_RATES$first_hour:DEMO_RATES$last_hour, 1), sample(0:59, 1))),
                  tz = "Europe/Berlin")
  min(t, now - 60)
}

# Erzeugt die Eintraege EINES Geraeteplans fuer die Tage `days` -- ohne
# Datenbank (testbar). Zufallszahlen: der Aufrufer setzt den Seed.
# Rueckgabe: list(cells = data.frame, remarks = data.frame, open_ne_left)
demo_plan_entries <- function(df, did, days, today = Sys.Date(), now = Sys.time(),
                              sched = demo_app_schedule(), open_ne_left = DEMO_RATES$open_ne_max) {
  hdr  <- trimws(ifelse(is.na(df$Header), "", as.character(df$Header)))
  task <- trimws(ifelse(is.na(df$Task),   "", as.character(df$Task)))
  eff  <- sched$schedule_header_of_rows(data.frame(Header = hdr, Task = task))  # wie die App
  raw  <- demo_raw_headers(hdr)
  rows <- which(!nzchar(hdr) & nzchar(task))
  kind <- vapply(task, demo_task_kind, "", USE.NAMES = FALSE)
  yesterday <- previous_workday(today)
  C <- list(); R <- list()
  add <- function(lst, ...) { x <- list(...); for (k in names(x)) lst[[k]] <- c(lst[[k]], x[[k]]); lst }

  for (d in as.list(days)) {
    workday <- is_workday(d); holiday <- is_de_holiday(d)
    for (r in rows) {
      h <- eff[r]
      due <- if (nzchar(h)) isTRUE(sched$is_header_due_on(h, d))
             else identical(raw[r], "Arbeitstäglich") && workday   # kein Zeitplan, aber werktags gemacht
      if (!due) next                                                     # inkl. "Bei Bedarf"
      val <- NA_character_; rem <- NULL; who <- sample(DEMO_STAFF, 1)
      if (!workday && h %in% DEMO_DAILY_HEADERS) {
        val <- if (holiday) "FT" else "WE"                               # wie auf Papier
      } else if (holiday) {
        val <- "FT"
      } else if (d == today) {
        if (runif(1) < DEMO_RATES$done_today) val <- paste0("✓ (", who, ")")
      } else {
        k <- kind[r]; must <- k %in% DEMO_NO_SKIP_KINDS
        p_done <- if (must) 1 else if (d == yesterday) DEMO_RATES$done_yesterday else DEMO_RATES$done_past
        u <- runif(1)
        ne_text <- demo_pick(DEMO_NE_TEXTS, k)
        if (u < p_done) {
          val <- paste0("✓ (", who, ")")
          if (runif(1) < DEMO_RATES$note_on_done)
            rem <- list(text = demo_pick(DEMO_NOTE_TEXTS, k), code = NA_character_, resolved = FALSE)
        } else if (u < p_done + DEMO_RATES$not_done && !is.na(ne_text)) {
          val <- "NE"
          open <- d >= today - 7 && open_ne_left > 0L
          if (open) open_ne_left <- open_ne_left - 1L
          rem <- list(text = ne_text, code = "NE", resolved = !open)
        } else if (u < p_done + DEMO_RATES$not_done + DEMO_RATES$no_analyses) {
          val <- "Ø"
        }                                                                # sonst: vergessen (leer)
      }
      if (is.na(val)) next
      ts <- .demo_ts(d, now)
      C <- add(C, device_id = did, row_index = as.integer(r),
               day = as.integer(format(d, "%d")), month = as.integer(format(d, "%m")),
               year = as.integer(format(d, "%Y")), value_text = val,
               updated_by = who, updated_at = as.numeric(ts),
               task_name = task[r], ref_date = format(d))
      if (!is.null(rem))
        R <- add(R, device_id = did, row_index = as.integer(r),
                 remark_date = format(d), remark_text = rem$text,
                 option_code = rem$code, updated_by = who,
                 updated_at = as.numeric(ts),
                 resolved_at = if (rem$resolved) min(as.numeric(ts) + 86400, as.numeric(now)) else NA_real_,
                 resolved_by = if (rem$resolved) sample(DEMO_STAFF, 1) else NA_character_)
    }
  }
  as_ts <- function(x) as.POSIXct(x, origin = "1970-01-01", tz = "Europe/Berlin")
  cells <- if (length(C)) as.data.frame(C, stringsAsFactors = FALSE) else data.frame()
  if (nrow(cells)) { cells$updated_at <- as_ts(cells$updated_at); cells$ref_date <- as.Date(cells$ref_date) }
  rems <- if (length(R)) as.data.frame(R, stringsAsFactors = FALSE) else data.frame()
  if (nrow(rems)) {
    rems$remark_date <- as.Date(rems$remark_date)
    rems$updated_at  <- as_ts(rems$updated_at); rems$resolved_at <- as_ts(rems$resolved_at)
  }
  list(cells = cells, remarks = rems, open_ne_left = open_ne_left)
}

# Beispielwerte fuer die datumsgesteuerten Erinnerungen eines Geraeteplans
# (device_task_meta), ohne Datenbank: Fotometerlampe (in 3 Tagen faellig),
# COBAS-Austausch (Pro I: erster Punkt jetzt faellig, sonst noch Zeit),
# O neg-Konserven (Ruecksendung in 6 Tagen). Zeigt jede Erinnerung in der Demo.
demo_plan_meta <- function(df, did, today = Sys.Date()) {
  hdr  <- trimws(ifelse(is.na(df$Header), "", as.character(df$Header)))
  task <- trimws(ifelse(is.na(df$Task),   "", as.character(df$Task)))
  raw  <- demo_raw_headers(hdr)
  out <- list(); first_replacement <- TRUE
  for (r in which(!nzchar(hdr) & nzchar(task))) {
    replaced <- as.Date(NA); expiry <- as.Date(NA)
    if (is_lamp_task(did, task[r])) {
      replaced <- today - (LAMP_INTERVAL_DAYS - 3L)
    } else if (is_last_replaced_task(task[r])) {
      m <- extract_replacement_months(task[r])
      replaced <- if (identical(did, "g4") && first_replacement && !is.na(m)) today - m * 31L else today - 20L
      first_replacement <- FALSE
    } else if (is_oneg_task(task[r], raw[r])) {
      expiry <- today + ONEG_RETURN_DAYS + 6L
    } else next
    out[[length(out) + 1L]] <- data.frame(device_id = did, row_index = as.integer(r),
      last_replaced_date = replaced, expiry_date = expiry, updated_by = "kmu",
      stringsAsFactors = FALSE)
  }
  if (length(out)) do.call(rbind, out) else data.frame()
}

# Beispiele fuer "Info / Wartung bei Bedarf" (device_info_note).
demo_info_notes <- function(today = Sys.Date()) {
  data.frame(
    device_id  = c("g4", "g5", "g7"),
    note_date  = today - c(3L, 10L, 6L),
    note_text  = c("Nadelreinigung außerhalb des Plans durchgeführt.",
                   "Messzelle gewechselt (Techniker).",
                   "Probennehmer nach Fehlermeldung gereinigt."),
    created_by = c("kmu", "tno", "abe"),
    stringsAsFactors = FALSE)
}

# Zeitraum: 1. des Vormonats bis heute. Seed = Datum -> pro Tag reproduzierbar.
demo_seed <- function(con, today = Sys.Date(), now = Sys.time()) {
  set.seed(as.integer(format(today, "%Y%m%d")))
  first_prev <- seq(as.Date(format(today, "%Y-%m-01")), by = "-1 month", length.out = 2)[2]
  days <- seq(first_prev, today, by = "day")
  sched <- demo_app_schedule()
  cells <- list(); rems <- list(); metas <- list(); open_left <- DEMO_RATES$open_ne_max

  devs <- DBI::dbGetQuery(con, "SELECT device_id FROM devices ORDER BY device_id")$device_id
  for (did in devs) {
    df <- tryCatch(load_device_table(con, did), error = function(e) NULL)
    if (is.null(df)) {
      df <- create_initial_table(did)
      save_device_table(con, did, df, "<system>")
    }
    if (is.null(df) || !nrow(df) || !"Task" %in% names(df)) next
    res <- demo_plan_entries(df, did, days, today, now, sched, open_left)
    open_left <- res$open_ne_left
    cells[[did]] <- res$cells; rems[[did]] <- res$remarks
    metas[[did]] <- demo_plan_meta(df, did, today)
  }
  metas <- do.call(rbind, Filter(nrow, metas))
  if (!is.null(metas) && nrow(metas)) DBI::dbAppendTable(con, "device_task_meta", metas)
  notes <- demo_info_notes(today)
  DBI::dbAppendTable(con, "device_info_note", notes[notes$device_id %in% devs, , drop = FALSE])
  cells <- do.call(rbind, Filter(nrow, cells)); rems <- do.call(rbind, Filter(nrow, rems))
  if (is.null(cells) || !nrow(cells)) return(invisible(0L))

  DBI::dbAppendTable(con, "device_cell_status",
    cells[, c("device_id", "row_index", "day", "month", "year",
              "value_text", "updated_by", "updated_at")])
  if (!is.null(rems) && nrow(rems)) DBI::dbAppendTable(con, "device_task_remark", rems)

  # Passende Eintraege im Aenderungsprotokoll, damit es nicht leer ist.
  DBI::dbAppendTable(con, "app_audit_log", data.frame(
    ts = cells$updated_at, username = cells$updated_by, user_role = "user",
    action = "eintrag.neu", entity_type = "wartungseintrag",
    entity_id = sprintf("Zeile %s | %s", cells$row_index,
                        format(cells$ref_date, "%d.%m.%Y")),
    device_id = cells$device_id, task_name = cells$task_name,
    ref_date = cells$ref_date, row_index = cells$row_index,
    new_value = cells$value_text, app_version = APP_VERSION,
    stringsAsFactors = FALSE))

  DBI::dbExecute(con, "
    INSERT INTO app_feedback (created_at, created_by, device_id, category, message)
    VALUES (NOW() - INTERVAL '2 days', 'kmu', 'g7', 'Verbesserungsvorschlag',
            'Könnte die Monatsübersicht auch die Bemerkungen direkt anzeigen?')")
  invisible(nrow(cells))
}

# ---- Geraete, die die Demo nicht zeigt (Wunsch 24.11.2026) --------------------
# Sysmex XQ-320 ZL (g15), ROTEM Sigma (g11), CS 2 (g16), COBAS Pro II (g5),
# Hydrasys (g8). ensure_schema() legt alle Geraete bei jedem Start wieder an,
# deshalb nach jedem ensure_schema() aufrufen. Nicht alle Tabellen loeschen per
# CASCADE mit -> zuerst die Zeilen dieser Geraete in allen Tabellen mit
# device_id, dann das Geraet; Reihenfolge per Wiederholung (Fremdschluessel).
DEMO_HIDDEN_DEVICES <- c("g5", "g8", "g11", "g15", "g16")
DEMO_SEED_VERSION   <- "2026-11-24"   # aendern -> Demo wird beim naechsten Aufruf neu befuellt
demo_hide_devices <- function(con, ids = DEMO_HIDDEN_DEVICES) {
  tabs <- DBI::dbGetQuery(con, "
    SELECT table_name FROM information_schema.columns
     WHERE table_schema = 'public' AND column_name = 'device_id'
       AND table_name <> 'devices'")$table_name
  ids_sql <- paste(DBI::dbQuoteString(con, ids), collapse = ", ")
  todo <- c(unique(tabs), "devices")
  for (pass in 1:5) {
    failed <- character(0)
    for (t in todo) {
      ok <- tryCatch({
        DBI::dbExecute(con, paste0("DELETE FROM ", DBI::dbQuoteIdentifier(con, t),
                                   " WHERE device_id IN (", ids_sql, ")")); TRUE
      }, error = function(e) FALSE)
      if (!ok) failed <- c(failed, t)
    }
    if (!length(failed)) return(invisible(TRUE))
    todo <- failed
  }
  message("[Demo] Geraete nicht vollstaendig entfernt: ", paste(todo, collapse = ", "))
  invisible(FALSE)
}
# Wochenend-"WE" (1.11.0) betrifft nur g15 -- in der Demo nicht vorhanden.
if (exists("AUTO_WEEKEND_TASKS"))
  AUTO_WEEKEND_TASKS <- AUTO_WEEKEND_TASKS[setdiff(names(AUTO_WEEKEND_TASKS), DEMO_HIDDEN_DEVICES)]

# ---- 2. Taegliches Zuruecksetzen ----------------------------------------------
demo_full_reset <- function(con) {
  tabs <- DBI::dbGetQuery(con, "
    SELECT tablename FROM pg_tables
     WHERE schemaname = 'public' AND tablename <> 'demo_meta'")$tablename
  for (t in tabs)
    DBI::dbExecute(con, paste("DROP TABLE IF EXISTS",
                              DBI::dbQuoteIdentifier(con, t), "CASCADE"))
  try(audit_clear_task_cache(), silent = TRUE)
  ensure_schema()
  demo_hide_devices(con)
  demo_tidy_users(con)
  n <- demo_seed(con)
  message(sprintf("[Demo] Datenbank zurueckgesetzt, %s Beispieleintraege.", n))
}

# Setzt die Demo zurueck, wenn das heute noch nicht geschehen ist. Ein
# Advisory-Lock verhindert, dass zwei R-Prozesse gleichzeitig zuruecksetzen.
demo_reset_if_due <- function() {
  con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
  last <- function() DBI::dbGetQuery(con,
    "SELECT value FROM demo_meta WHERE key = 'last_reset'")$value
  today <- paste0(format(Sys.Date()), "|", DEMO_SEED_VERSION)   # neue Version -> sofort neu
  if (identical(last(), today)) return(invisible(FALSE))
  DBI::dbExecute(con, "SELECT pg_advisory_lock(73001)")
  on.exit(try(DBI::dbExecute(con, "SELECT pg_advisory_unlock(73001)"), silent = TRUE),
          add = TRUE, after = FALSE)
  if (identical(last(), today)) return(invisible(FALSE))
  demo_full_reset(con)
  DBI::dbExecute(con, "
    INSERT INTO demo_meta (key, value) VALUES ('last_reset', $1)
    ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value", params = list(today))
  invisible(TRUE)
}

# Nach ensure_schema() beim Prozessstart aufgerufen (siehe app.R).
demo_after_schema <- function() {
  con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
  demo_hide_devices(con)        # ensure_schema() legt alle Geraete wieder an
  demo_tidy_users(con)
  demo_reset_if_due()
}

# Zu Beginn jeder Sitzung (aus R/09_demo_server.R): neuer Tag -> frische
# Daten, Demo-Admin sicherstellen.
demo_session_start <- function() {
  tryCatch({
    demo_reset_if_due()
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    demo_tidy_users(con)
  }, error = function(e) message("[Demo] Vorbereitung: ", conditionMessage(e)))
}
