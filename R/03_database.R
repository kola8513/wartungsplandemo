# =============================================================================
# 03_database.R
# PostgreSQL connection handling, schema setup and layout/serial/image persistence.
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# =============================================================================


# ----------------------------- DB CONFIG  ----------------------------
# Zugangsdaten kommen ausschliesslich aus Umgebungsvariablen (~/.Renviron oder
# der systemd-Unit des Shiny-Servers) und stehen NIE im Quellcode -- damit
# koennen app.R und das Git-Repository gefahrlos geteilt werden.
#
# Benoetigt: DB_NAME, DB_HOST, DB_USER, DB_PASSWORD   (optional: DB_PORT)
#
# Umgebungen (gleiche app.R, eigener Ordner, eigene .Renviron):
#   Produktion  /srv/shiny-server/wartungsplan/       DB_NAME=postgresdb, DB_USER=...
#   Test        /srv/shiny-server/wartungsplan-test/  Test_DB_NAME=wartungsplan_test, Test_DB_USER=...
# Die Test-App liest NUR Test_DB_*; der Name muss auf "_test" enden. Unter DB_*
# sind Test- und Demo-Datenbanken verboten. So laeuft die Test-App nie
# versehentlich auf echten Daten und die Produktion nie auf Testdaten.
# (Demo_DB_* gehoert zur eigenen Demo-App wartungsplandemo.)
DB_REQUIRED_VARS <- c("DB_NAME", "DB_HOST", "DB_USER", "DB_PASSWORD")

db_env_prefix <- function() {
  val  <- function(v) trimws(Sys.getenv(v))
  prod <- nzchar(val("DB_NAME")); test <- nzchar(val("Test_DB_NAME"))
  if (prod && test)
    stop("In der .Renviron stehen DB_NAME und Test_DB_NAME \u2013 bitte nur eines davon.", call. = FALSE)
  if (test) {
    if (!grepl("_test$", val("Test_DB_NAME")))
      stop("Test_DB_NAME muss auf _test enden (z. B. wartungsplan_test).", call. = FALSE)
    return("Test_")
  }
  if (prod && grepl("_(test|demo)$", val("DB_NAME")))
    stop("DB_NAME zeigt auf eine Test-/Demo-Datenbank. F\u00fcr die Test-App ",
         "Test_DB_NAME, Test_DB_USER usw. verwenden.", call. = FALSE)
  if (!prod && nzchar(val("Demo_DB_NAME")))
    stop("Demo_DB_* geh\u00f6rt zur Demo-App (wartungsplandemo), nicht zu dieser App.", call. = FALSE)
  ""
}
# DB-Variable der aktuellen Umgebung lesen, z. B. db_env("DB_NAME").
db_env <- function(name, default = "") env_trim(paste0(db_env_prefix(), name), default)

# Fail fast mit einer verstaendlichen Meldung, statt mit einem kryptischen
# libpq-Fehler abzubrechen, wenn eine Variable fehlt.
# Liest eine Umgebungsvariable und entfernt Leerzeichen sowie Windows-"\r":
# eine unter Windows bearbeitete/hochgeladene .Renviron (CRLF) liefert sonst
# z. B. DB_PASSWORD="geheim\r" und Postgres meldet "password authentication
# failed".
env_trim <- function(name, default = "") trimws(Sys.getenv(name, default))

check_db_env <- function() {
  pre <- db_env_prefix()
  missing <- DB_REQUIRED_VARS[!nzchar(vapply(DB_REQUIRED_VARS, db_env, character(1)))]
  if (length(missing))
    stop(paste0(
      "Datenbank-Zugangsdaten fehlen: ", paste0(pre, missing, collapse = ", "), ".\n",
      "Bitte in der .Renviron im App-Ordner setzen (eine Zeile je Angabe, ",
      "ohne Leerzeichen um das =, Passwort ohne $ # ' \" und Leerzeichen):\n",
      sprintf("  %sDB_NAME=%s\n  %sDB_HOST=127.0.0.1\n  %sDB_PORT=5433\n",
              pre, if (nzchar(pre)) "wartungsplan_test" else "postgresdb", pre, pre),
      sprintf("  %sDB_USER=...\n  %sDB_PASSWORD=...\n", pre, pre),
      "Danach restart.txt im App-Ordner neu speichern (touch)."), call. = FALSE)
  invisible(TRUE)
}

# Fuer den Hinweis "TESTUMGEBUNG" auf der Anmeldeseite und im Menue.
APP_IS_TEST <- tryCatch(identical(db_env_prefix(), "Test_"), error = function(e) FALSE)

# Opens a NEW database connection (connect + SET timezone).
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
  
  return(con)
}

# ---- Shared connection ---------------------------------------------------
# Rueckmeldung aus dem Labor: die App "haengt" beim Oeffnen eines Geraets.
# Bisher oeffnete JEDER Datenbankzugriff eine neue Verbindung (Verbindungs-
# aufbau + SET timezone) und schloss sie wieder -- beim Oeffnen eines
# Geraets mit seinen taeglichen Aufgaben rund 8-10 Mal, nach jedem Haken
# erneut. Jetzt teilen sich alle Zugriffe des R-Prozesses EINE Verbindung.
# Das ist sicher, weil R single-threaded ist: Shiny-Sitzungen laufen
# nacheinander, nie gleichzeitig auf derselben Verbindung.
#  * Vor jeder Nutzung prueft ein "SELECT 1", ob die Verbindung noch lebt
#    (DB-Neustart, Netzabbruch, abgebrochene Transaktion) -- sonst wird
#    automatisch neu verbunden.
#  * dbDisconnect() auf die geteilte Verbindung ist ein No-op (siehe unten),
#    damit die vorhandenen on.exit(dbDisconnect(con))-Aufrufe unveraendert
#    bleiben koennen.
#  * Abschalten (altes Verhalten): Umgebungsvariable DB_SHARED_CONNECTION=0.
.pg_shared <- new.env(parent = emptyenv())

pg_con <- function() {
  if (identical(env_trim("DB_SHARED_CONNECTION", "1"), "0"))
    return(pg_connect_new())
  con <- .pg_shared$con
  if (!is.null(con)) {
    alive <- tryCatch({
      DBI::dbIsValid(con) && { DBI::dbGetQuery(con, "SELECT 1"); TRUE }
    }, error = function(e) FALSE)
    if (isTRUE(alive)) return(con)
    suppressWarnings(try(DBI::dbDisconnect(con), silent = TRUE))
    .pg_shared$con <- NULL
  }
  con <- pg_connect_new()
  .pg_shared$con <- con
  con
}

# Masks DBI::dbDisconnect for the unqualified dbDisconnect(con) calls in this
# app: the shared connection stays open, any other connection is closed.
dbDisconnect <- function(conn, ...) {
  if (!is.null(.pg_shared$con) && identical(conn, .pg_shared$con))
    return(invisible(TRUE))
  DBI::dbDisconnect(conn, ...)
}

# Close the shared connection when the app stops.
shiny::onStop(function() {
  if (!is.null(.pg_shared$con))
    try(DBI::dbDisconnect(.pg_shared$con), silent = TRUE)
  .pg_shared$con <- NULL
})


has_column <- function(con, table_name, column_name) {
  q <- "SELECT 1 FROM information_schema.columns
        WHERE table_schema='public' AND table_name=$1 AND column_name=$2"
  nrow(DBI::dbGetQuery(con, q, params = list(table_name, column_name))) > 0
}

# ---- Lab-specific settings (since 1.12.0) ----------------------------------
# Names and initials of real staff do not belong in the (public) code. They
# come from the .Renviron of the app folder, next to the DB_* lines:
#   WP_ADMIN_CONTACT="Vorname, Vorname oder Vorname"  -> shown to staff as the
#                       people to contact (login page, two notices)
#   WP_SEED_ADMINS=abc,def    -> initials created/kept as admins on start-up
#   WP_LAYOUT_EDITORS=xyz     -> non-admins who may open "Kopf-/Fusszeile"
# Without these lines the app uses neutral wording, seeds no admins and only
# admins see the layout page.
env_list <- function(var) {
  v <- trimws(strsplit(Sys.getenv(var), ",", fixed = TRUE)[[1]])
  v[nzchar(v)]
}

# Text for "who to contact"; the generic wording when nothing is configured.
admin_contact_text <- function() {
  v <- trimws(Sys.getenv("WP_ADMIN_CONTACT"))
  if (nzchar(v)) v else "Ihre Administratorin oder Ihren Administrator"
}

# Initials to seed as admins. Same rule as the initials_format constraint
# (2-5 lowercase letters); anything else is skipped with a message.
seed_admin_initials <- function() {
  v <- tolower(env_list("WP_SEED_ADMINS"))
  bad <- v[!grepl("^[a-z]{2,5}$", v)]
  if (length(bad))
    message("WP_SEED_ADMINS: ignored (2-5 lowercase letters expected): ",
            paste(bad, collapse = ", "))
  setdiff(v, bad)
}

# May this user open the header/footer page? Admins always; others only if
# listed in WP_LAYOUT_EDITORS. (Saving still requires the admin role.)
can_open_layout <- function(user, role) {
  identical(role, "admin") ||
    (!is.null(user) && length(user) == 1L && user %in% env_list("WP_LAYOUT_EDITORS"))
}

ensure_schema <- function() {
  con <- pg_con()
  on.exit(dbDisconnect(con), add = TRUE)
  
  # NOTE: The block that used to sit here ran, on every restart:
  #   DELETE FROM device_tables WHERE device_id = 'gN'
  # for g1..g11, g15, g16, g17 -- "to force rebuild from template".
  #
  # This was the root cause of the "Monatsübersicht shows the wrong
  # person's initials" bug. Checkmarks live in device_cell_status keyed by
  # ROW POSITION, independently of device_tables. Wiping device_tables made
  # the next open rebuild the task structure from the hardcoded template --
  # and whenever a template had been restructured (rows added/split/moved,
  # as happened for g1 and g7), the rebuilt rows no longer lined up with the
  # old checkmarks' row positions. Result: a checkmark A genuinely made on
  # one task would re-appear, still bearing A's initials, on whatever task
  # now occupied that row number -- and shift again on every further
  # restructure. The updated_by/initials logic itself was always correct;
  # only the structure/history alignment was being broken here.
  #
  # The block is removed entirely. Structure now persists across restarts,
  # so history stays aligned with it, and admin task add/edit/delete edits
  # are no longer silently reverted. New devices seed themselves on first
  # open via create_initial_table(); genuine future template changes should
  # go through the admin task tools (which remap history safely) rather than
  # a blanket wipe.
  
  # Users
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS app_users (
      username      TEXT PRIMARY KEY,
      password_hash TEXT,
      must_reset    BOOLEAN NOT NULL DEFAULT TRUE,
      created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      last_login    TIMESTAMPTZ,
      role          TEXT NOT NULL DEFAULT 'user'
    );
  ")
  dbExecute(con, "ALTER TABLE app_users ADD COLUMN IF NOT EXISTS initials TEXT;")
  dbExecute(con, "ALTER TABLE app_users ADD COLUMN IF NOT EXISTS role TEXT NOT NULL DEFAULT 'user';")
  dbExecute(con, "ALTER TABLE app_users ADD COLUMN IF NOT EXISTS must_reset BOOLEAN NOT NULL DEFAULT TRUE;")
  dbExecute(con, "ALTER TABLE app_users ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT NOW();")
  dbExecute(con, "ALTER TABLE app_users ADD COLUMN IF NOT EXISTS last_login TIMESTAMPTZ;")
  dbExecute(con, "ALTER TABLE app_users ADD COLUMN IF NOT EXISTS security_question TEXT;")
  dbExecute(con, "ALTER TABLE app_users ADD COLUMN IF NOT EXISTS security_answer_hash TEXT;")
  try(dbExecute(con, "
    ALTER TABLE app_users
      ADD CONSTRAINT initials_format CHECK (initials IS NULL OR initials ~ '^[a-z]{2,5}$');
  "), silent = TRUE)
  
  # Devices
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS devices (
      device_id TEXT PRIMARY KEY,
      label     TEXT NOT NULL
    );
  ")
  
  # Base grids (no working cols)
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS device_tables (
      device_id  TEXT PRIMARY KEY REFERENCES devices(device_id),
      data_json  JSONB NOT NULL,
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      updated_by TEXT
    );
  ")
  
  # Legacy row status
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS task_status (
      device_id  TEXT NOT NULL REFERENCES devices(device_id),
      row_index  INT  NOT NULL,
      done       BOOLEAN NOT NULL DEFAULT FALSE,
      comment    TEXT,
      updated_by TEXT,
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      PRIMARY KEY (device_id, row_index)
    );
  ")
  
  # Per-cell status (row x day)
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS device_cell_status (
      device_id  TEXT    NOT NULL REFERENCES devices(device_id) ON DELETE CASCADE,
      row_index  INT     NOT NULL,
      day        INT     NOT NULL CHECK (day BETWEEN 1 AND 31),
      value_text TEXT     NOT NULL,
      updated_by TEXT     NOT NULL,
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      PRIMARY KEY (device_id, row_index, day)
    );
  ")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_cell_status_device ON device_cell_status(device_id);")
  
  # ---- Migration: add month/year columns so historical months are preserved ----
  tryCatch({
    dbExecute(con, "ALTER TABLE device_cell_status ADD COLUMN IF NOT EXISTS month INT;")
    dbExecute(con, "ALTER TABLE device_cell_status ADD COLUMN IF NOT EXISTS year  INT;")
    # Backfill from updated_at (one-time)
    dbExecute(con, "UPDATE device_cell_status
                       SET month = EXTRACT(MONTH FROM updated_at)::int
                     WHERE month IS NULL;")
    dbExecute(con, "UPDATE device_cell_status
                       SET year = EXTRACT(YEAR FROM updated_at)::int
                     WHERE year IS NULL;")
    dbExecute(con, "ALTER TABLE device_cell_status ALTER COLUMN month SET NOT NULL;")
    dbExecute(con, "ALTER TABLE device_cell_status ALTER COLUMN year  SET NOT NULL;")
    
    # Swap PK to include month/year, if not already done
    has_new_pk <- tryCatch({
      r <- DBI::dbGetQuery(con, "
        SELECT a.attname
          FROM pg_index i
          JOIN pg_attribute a ON a.attrelid = i.indrelid AND a.attnum = ANY(i.indkey)
         WHERE i.indrelid = 'device_cell_status'::regclass AND i.indisprimary
      ")
      all(c("month","year") %in% r$attname)
    }, error = function(e) FALSE)
    if (!isTRUE(has_new_pk)) {
      dbExecute(con, "ALTER TABLE device_cell_status DROP CONSTRAINT IF EXISTS device_cell_status_pkey;")
      dbExecute(con, "ALTER TABLE device_cell_status
                       ADD PRIMARY KEY (device_id, row_index, day, month, year);")
    }
    dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_cell_status_dev_my
                       ON device_cell_status(device_id, year, month);")
  }, error = function(e) message("device_cell_status migration: ", conditionMessage(e)))
  
  # Per-task / per-day remarks (Bemerkungen). Keyed by full date so previous
  # days' remarks can be surfaced when a user opens today's tasks.
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS device_task_remark (
      device_id   TEXT NOT NULL REFERENCES devices(device_id) ON DELETE CASCADE,
      row_index   INT  NOT NULL,
      remark_date DATE NOT NULL,
      remark_text TEXT,
      option_code TEXT,
      updated_by  TEXT NOT NULL,
      updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      PRIMARY KEY (device_id, row_index, remark_date)
    );
  ")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_task_remark_device_date ON device_task_remark(device_id, remark_date);")

  # Resolution state for "NE – Nicht erledigt" remarks. Only NE entries keep
  # nagging colleagues at every login; every other option code (WE, FT, Ø,
  # W.e., ne, D, sQ …) is pure documentation for the Monatsübersicht.
  # resolved_at is set as soon as somebody corrects the task to "erledigt"
  # (or explicitly closes the remark), which permanently silences the popup.
  dbExecute(con, "ALTER TABLE device_task_remark ADD COLUMN IF NOT EXISTS resolved_at TIMESTAMPTZ;")
  dbExecute(con, "ALTER TABLE device_task_remark ADD COLUMN IF NOT EXISTS resolved_by TEXT;")
  dbExecute(con, "
    CREATE INDEX IF NOT EXISTS idx_task_remark_open_ne
      ON device_task_remark(device_id, row_index)
     WHERE option_code = 'NE' AND resolved_at IS NULL;
  ")

  # Per-user "Als gelesen markieren" for open NE remarks. Acknowledging is
  # personal: it only silences the reminder for the user who clicked it, so
  # colleagues still get notified about the same open task.
  # `acked_update_at` stores the remark's updated_at at acknowledge time --
  # if someone later edits that remark (new text / re-opened), it becomes
  # newer than the stored value and the reminder resurfaces for everyone.
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS device_task_remark_ack (
      device_id       TEXT NOT NULL,
      row_index       INT  NOT NULL,
      remark_date     DATE NOT NULL,
      username        TEXT NOT NULL,
      acked_update_at TIMESTAMPTZ NOT NULL,
      acked_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      PRIMARY KEY (device_id, row_index, remark_date, username)
    );
  ")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_remark_ack_user
                     ON device_task_remark_ack(username, device_id);")
  
  # Per-task row-level metadata. Currently stores the "zuletzt getauscht am"
  # date for tasks that ask the user to record when a part was last replaced.
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS device_task_meta (
      device_id          TEXT NOT NULL REFERENCES devices(device_id) ON DELETE CASCADE,
      row_index          INT  NOT NULL,
      last_replaced_date DATE,
      updated_by         TEXT,
      updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      PRIMARY KEY (device_id, row_index)
    );
  ")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_task_meta_device ON device_task_meta(device_id);")
  # Verfallsdatum (z. B. naechste O neg-Konserve am Probenannahmeplatz)
  dbExecute(con, "ALTER TABLE device_task_meta ADD COLUMN IF NOT EXISTS expiry_date DATE;")
  
  # Per-device layout table
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS device_layout (
      device_id   TEXT PRIMARY KEY REFERENCES devices(device_id),
      title       TEXT,
      footer_text TEXT,
      footer_path TEXT,
      footer_mime TEXT,
      updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      updated_by  TEXT
    );
  ")
  
  # Add columns to device_layout
  dbExecute(con, "ALTER TABLE device_layout ADD COLUMN IF NOT EXISTS version TEXT;")
  dbExecute(con, "ALTER TABLE device_layout ADD COLUMN IF NOT EXISTS valid_from DATE;")
  dbExecute(con, "ALTER TABLE device_layout ADD COLUMN IF NOT EXISTS serial_numbers JSONB;")
  # Hochgeladenes Geraetebild als Base64-Text (1.13.0)
  dbExecute(con, "ALTER TABLE device_layout ADD COLUMN IF NOT EXISTS image_data TEXT;")
  dbExecute(con, "ALTER TABLE device_layout ADD COLUMN IF NOT EXISTS image_mime TEXT;")

  # App-level images
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS app_images (
      id         TEXT PRIMARY KEY,
      img_path   TEXT,
      img_mime   TEXT,
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      updated_by TEXT
    );
  ")
  
  dbExecute(con, "
    INSERT INTO app_images (id, img_path)
    VALUES ('hub_header', NULL)
    ON CONFLICT (id) DO NOTHING;
  ")
  # Hochgeladenes Logo als Base64-Text (1.13.0)
  dbExecute(con, "ALTER TABLE app_images ADD COLUMN IF NOT EXISTS img_data TEXT;")

  # Kopf-Logo: www/klinikum-logo.png (1.10.0, ersetzt hub-header.png).
  # Nur leere Pfade oder der alte Standard werden umgestellt -- ein Pfad,
  # den ein Admin im Layout-Tab bewusst gesetzt hat, bleibt.
  dbExecute(con, "
    UPDATE app_images
       SET img_path = 'klinikum-logo.png'
     WHERE id = 'hub_header'
       AND (img_path IS NULL OR img_path = '' OR img_path = 'hub-header.png');
  ")
  
  # Serial number history table
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS serial_number_history (
      id SERIAL PRIMARY KEY,
      device_id TEXT NOT NULL REFERENCES devices(device_id),
      device_name TEXT NOT NULL,
      old_serial TEXT,
      new_serial TEXT NOT NULL,
      changed_by TEXT NOT NULL,
      changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
  ")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_serial_history_device ON serial_number_history(device_id);")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_serial_history_date ON serial_number_history(changed_at DESC);")
  
  # "Als gelesen markieren" for the open-tasks login popup: one row per day,
  # storing a fingerprint of which devices/counts were shown. As long as the
  # fingerprint doesn't change, the popup stays suppressed for the rest of
  # that day (across logins/users); a genuinely new/changed open task
  # produces a different fingerprint, so the popup reappears for that.
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS due_dialog_ack (
      ack_date    DATE PRIMARY KEY,
      fingerprint TEXT NOT NULL,
      acked_by    TEXT,
      acked_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
  ")
  
  # User feedback / issue reports about the Wartungsplan. Any user can submit;
  # only admins can view them (in the Admin "Feedback" tab). `device_id` is
  # optional context (which device the feedback is about).
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS app_feedback (
      id           SERIAL PRIMARY KEY,
      created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      created_by   TEXT,
      device_id    TEXT,
      category     TEXT,
      message      TEXT NOT NULL,
      resolved     BOOLEAN NOT NULL DEFAULT FALSE
    );
  ")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_feedback_date ON app_feedback(created_at DESC);")
  
  # ---- Info / Wartung bei Bedarf -------------------------------------------
  # Freitext je Gerät und Tag für Arbeiten außerhalb des Plans (Nadelreinigung,
  # Messzellwechsel, ...). Bewusst eine eigene Tabelle ohne row_index: die
  # Einträge hängen an keiner Planzeile, sind nie fällig oder überfällig und
  # gelten automatisch für jedes Gerät. Löschen ist ein Soft-Delete
  # (deleted_at), damit der Eintrag für die Rückverfolgbarkeit erhalten bleibt.
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS device_info_note (
      id          BIGSERIAL PRIMARY KEY,
      device_id   TEXT NOT NULL REFERENCES devices(device_id) ON DELETE CASCADE,
      note_date   DATE NOT NULL,
      note_text   TEXT NOT NULL,
      created_by  TEXT NOT NULL,
      created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      updated_by  TEXT,
      updated_at  TIMESTAMPTZ,
      deleted_at  TIMESTAMPTZ,
      deleted_by  TEXT
    );
  ")
  dbExecute(con, "ALTER TABLE device_info_note ADD COLUMN IF NOT EXISTS updated_by TEXT;")
  dbExecute(con, "ALTER TABLE device_info_note ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ;")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_info_note_device_date ON device_info_note(device_id, note_date);")

  # ---- Audit-Trail / Änderungsprotokoll -------------------------------------
  # Append-only record of who changed what, when. Required for traceability in
  # an accredited lab (DIN EN ISO 15189): every entry in the Wartungsplan must
  # be attributable to a person and later corrections must remain visible.
  #
  # Design notes:
  #   * Append-only. Nothing in the app ever UPDATEs or DELETEs a row here.
  #   * `old_value` / `new_value` make a correction reconstructable: if
  #     somebody overwrites a "✓" with "NE", both states stay on record.
  #   * `entity_type` / `entity_id` keep it generic, so new features can log
  #     without a schema change (e.g. 'task' + 'g5#18@2026-09-14').
  #   * `details` is free-form JSON-ish text for anything that does not fit.
  dbExecute(con, "
    CREATE TABLE IF NOT EXISTS app_audit_log (
      id          BIGSERIAL PRIMARY KEY,
      ts          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      username    TEXT,
      user_role   TEXT,
      action      TEXT NOT NULL,
      entity_type TEXT,
      entity_id   TEXT,
      device_id   TEXT,
      task_name   TEXT,
      ref_date    DATE,
      row_index   INTEGER,
      old_value   TEXT,
      new_value   TEXT,
      details     TEXT,
      session_id  TEXT,
      client_ip   TEXT,
      app_version TEXT
    );
  ")
  # Idempotent für Installationen, die eine frühere Fassung der Tabelle haben.
  for (col in c("task_name TEXT", "ref_date DATE", "row_index INTEGER"))
    try(dbExecute(con, paste0("ALTER TABLE app_audit_log ADD COLUMN IF NOT EXISTS ", col)),
        silent = TRUE)
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_audit_ts     ON app_audit_log(ts DESC);")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_audit_user   ON app_audit_log(username);")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_audit_device ON app_audit_log(device_id, ts DESC);")
  dbExecute(con, "CREATE INDEX IF NOT EXISTS idx_audit_action ON app_audit_log(action);")
  
  # ---- Release-Historie -----------------------------------------------------
  # Damit das Änderungsprotokoll auch die Software-Historie zeigt (vergleichbar
  # mit der Commit-Liste auf GitHub), werden die Versionen in derselben
  # Tabelle als Einträge vom Typ 'version' geführt. `ON CONFLICT DO NOTHING`
  # über einen eindeutigen Index sorgt dafür, dass jede Version bei jedem
  # Start höchstens einmal angelegt wird.
  dbExecute(con, "
    CREATE UNIQUE INDEX IF NOT EXISTS idx_audit_release_once
      ON app_audit_log (entity_id) WHERE action = 'version.veroeffentlicht';
  ")
  for (r in APP_RELEASES) {
    try(dbExecute(con, "
      INSERT INTO app_audit_log (ts, username, user_role, action, entity_type,
                                 entity_id, new_value, details, app_version)
      VALUES ($1::date, 'System', 'system', 'version.veroeffentlicht', 'version',
              $2, $3, $4, $2)
      ON CONFLICT DO NOTHING
    ", params = list(r$date, r$version, r$title,
                     paste(r$changes, collapse = "\n"))), silent = TRUE)
  }
  
  # ---- Einmalige Übernahme der bisherigen Historie --------------------------
  # Das Protokoll startet sonst leer, obwohl in `device_cell_status` und
  # `device_task_remark` bereits Monate an Einträgen liegen -- jeweils mit
  # `updated_by` und `updated_at`. Diese werden einmalig als Bestandseinträge
  # übernommen, klar als 'bestand' gekennzeichnet, damit sie nicht mit
  # lückenlos live protokollierten Änderungen verwechselt werden.
  #
  # Der Marker verhindert, dass die Übernahme bei jedem Start erneut läuft.
  already <- tryCatch(
    DBI::dbGetQuery(con, "SELECT 1 FROM app_audit_log
                           WHERE action = 'bestand.uebernommen' LIMIT 1"),
    error = function(e) data.frame())
  if (!nrow(already)) {
    try({
      dbExecute(con, "
        INSERT INTO app_audit_log (ts, username, user_role, action, entity_type,
                                   entity_id, details, app_version)
        SELECT NOW(), 'System', 'system', 'bestand.uebernommen', 'system',
               'Initiale Datenuebernahme',
               'Bestehende Eintraege und Bemerkungen wurden in das Protokoll uebernommen.',
               $1
      ", params = list(APP_VERSION))
      # Wartungseinträge
      dbExecute(con, "
        INSERT INTO app_audit_log (ts, username, user_role, action, entity_type,
                                   entity_id, device_id, ref_date, row_index,
                                   new_value, details, app_version)
        SELECT COALESCE(updated_at, NOW()), updated_by, 'user', 'eintrag.bestand',
               'wartungseintrag',
               'Zeile ' || row_index || ' | ' ||
                 to_char(make_date(year, month, day), 'DD.MM.YYYY'),
               device_id, make_date(year, month, day), row_index,
               value_text,
               'Aus dem Bestand uebernommen (vor Einfuehrung des Protokolls).',
               $1
          FROM device_cell_status
         WHERE value_text IS NOT NULL AND value_text <> ''
      ", params = list(APP_VERSION))
      # Bemerkungen
      dbExecute(con, "
        INSERT INTO app_audit_log (ts, username, user_role, action, entity_type,
                                   entity_id, device_id, ref_date, row_index,
                                   new_value, details, app_version)
        SELECT COALESCE(updated_at, NOW()), updated_by, 'user', 'bemerkung.bestand',
               'bemerkung',
               'Zeile ' || row_index || ' | ' || to_char(remark_date, 'DD.MM.YYYY'),
               device_id, remark_date, row_index,
               trim(both from COALESCE(option_code,'') || ' ' || COALESCE(remark_text,'')),
               'Aus dem Bestand uebernommen (vor Einfuehrung des Protokolls).',
               $1
          FROM device_task_remark
      ", params = list(APP_VERSION))
    }, silent = TRUE)
  }
  
  # Seed devices
  # Note: g12, g13, g14 (old Sysmex XP300/XQ-320 units) were decommissioned
  # -- their auto-rebuild lines above are already commented out and they're
  # not part of any Arbeitsplatz -- but they were never removed from this
  # seed list, so they kept being (re)created and inflating "Geräte gesamt".
  # Removed from the seed here, and actively cleaned up below.
  dbExecute(con, "
  INSERT INTO devices (device_id, label) VALUES
    ('g1',  'PFA, Cobas 411, Multiplate, MC1'),
    ('g2',  'Euroimmun Analyzer I'),
    ('g3',  'Cobas 8100'),
    ('g4',  'COBAS Pro I'),
    ('g5',  'COBAS Pro II'),
    ('g6',  'CS1'),
    ('g7',  'Hämatologie'),
    ('g8',  'Hydrasys'),                                         
    ('g9',  'Optilite'),
    ('g10', 'Phadia 250'),
    ('g11', 'ROTEM Sigma, Übersichtstabelle Kontrollen'),         
    ('g15', 'Sysmex XQ-320 ZL + Onko-Ambulanz, Kinderambulanz, DEL'),
    ('g16', 'CS2'),
    ('g17', 'Probenannahmeplatz')
  ON CONFLICT (device_id) DO UPDATE
    SET label = EXCLUDED.label;
")
  
  # Best-effort removal of the decommissioned g12/g13/g14 device rows. This
  # is wrapped in try(silent=TRUE) per device because a foreign key
  # violation (if any historical task/cell/remark data still references
  # them) would otherwise abort -- in that case the row is simply left in
  # place rather than losing that history, and "Geräte gesamt" will need a
  # manual look to fully resolve for that one device.
  for (.old_did in c("g12", "g13", "g14")) {
    try(dbExecute(con, "DELETE FROM devices WHERE device_id = $1", params = list(.old_did)),
        silent = TRUE)
  }
  
  # Seed admin users from WP_SEED_ADMINS (see "Lab-specific settings"; before
  # 1.12.0 the lab's initials were written here). They keep their password if
  # it is already set; only the role is enforced to 'admin'. New seeded users
  # have must_reset = TRUE so they set their own password on first login.
  for (uname in seed_admin_initials()) {
    dbExecute(con, "
      INSERT INTO app_users (username, role, must_reset, initials)
      VALUES ($1, 'admin', TRUE, $1)
      ON CONFLICT (username) DO UPDATE
        SET role = 'admin',
            initials = COALESCE(app_users.initials, EXCLUDED.initials);
    ", params = list(uname))
  }
}


# Helper functions for password reset
safe_equal <- function(a, b) {
  if (is.null(a) || is.null(b)) return(FALSE)
  identical(a, b)
}

# ---- Passwoerter --------------------------------------------------------------
# Rueckmeldung aus dem Labor: 8 Zeichen waren schwer zu merken. Mindestlaenge
# an EINER Stelle; gilt fuer Erstanmeldung, "Passwort vergessen" und
# "Passwort aendern". Gespeichert wird nur der bcrypt-Hash.
PASSWORD_MIN_CHARS    <- 4L
PASSWORD_RESET_TRIES  <- 5L   # falsche Antworten je Sitzung bei "Passwort vergessen"

# NULL when the new password is acceptable, otherwise the message to show.
password_problem <- function(p1, p2) {
  p1 <- as.character(p1 %||% ""); p2 <- as.character(p2 %||% "")
  if (nchar(p1) < PASSWORD_MIN_CHARS)
    return(sprintf("Passwort zu kurz (mindestens %d Zeichen).", PASSWORD_MIN_CHARS))
  if (!identical(p1, p2)) return("Passwörter stimmen nicht überein.")
  NULL
}

set_user_password <- function(con, username, new_pass) {
  DBI::dbExecute(con, "
    UPDATE app_users SET password_hash = $1, must_reset = FALSE WHERE username = $2
  ", params = list(bcrypt::hashpw(new_pass), username))
}

force_reset_db <- function(con, username) {
  DBI::dbExecute(con, "UPDATE app_users SET must_reset = TRUE, password_hash = NULL WHERE username = $1", 
                 params = list(username))
}

# Helper to load device layout (includes footer text/path and timestamps)
load_device_layout <- function(con, device_id) {
  res <- DBI::dbGetQuery(con, "
    SELECT title, footer_text, footer_path, footer_mime, updated_at, updated_by,
           version, valid_from
    FROM device_layout
    WHERE device_id = $1
  ", params = list(device_id))
  if (nrow(res) == 0) {
    return(list(title=NULL, footer_text=NULL, footer_path=NULL, footer_mime=NULL,
                updated_at=NULL, updated_by=NULL, version=NULL, valid_from=NULL))
  }
  list(
    title       = res$title[1],
    footer_text = res$footer_text[1],
    footer_path = res$footer_path[1],
    footer_mime = res$footer_mime[1],
    updated_at  = res$updated_at[1],
    updated_by  = res$updated_by[1],
    version     = res$version[1],
    valid_from  = res$valid_from[1]
  )
}

# Helper to save device layout (upsert)
save_device_layout <- function(con, device_id, title=NULL, footer_text=NULL,
                               footer_path=NULL, footer_mime=NULL, who=NULL,
                               version=NULL, valid_from=NULL) {
  
  # Convert NULL to NA for database compatibility
  title <- if (is.null(title)) NA_character_ else as.character(title)
  footer_text <- if (is.null(footer_text)) NA_character_ else as.character(footer_text)
  footer_path <- if (is.null(footer_path)) NA_character_ else as.character(footer_path)
  footer_mime <- if (is.null(footer_mime)) NA_character_ else as.character(footer_mime)
  who <- if (is.null(who)) NA_character_ else as.character(who)
  version <- if (is.null(version)) NA_character_ else as.character(version)
  valid_from <- if (is.null(valid_from)) NA_character_ else as.character(valid_from)
  
  DBI::dbExecute(con, "
    INSERT INTO device_layout (device_id, title, footer_text, footer_path, footer_mime, updated_at, updated_by, version, valid_from)
    VALUES ($1,$2,$3,$4,$5,NOW(),$6,$7,$8)
    ON CONFLICT (device_id) DO UPDATE
      SET title       = COALESCE(EXCLUDED.title,       device_layout.title),
          footer_text = COALESCE(EXCLUDED.footer_text, device_layout.footer_text),
          footer_path = COALESCE(EXCLUDED.footer_path, device_layout.footer_path),
          footer_mime = COALESCE(EXCLUDED.footer_mime, device_layout.footer_mime),
          version     = COALESCE(EXCLUDED.version,     device_layout.version),
          valid_from  = COALESCE(EXCLUDED.valid_from,  device_layout.valid_from),
          updated_at  = NOW(),
          updated_by  = EXCLUDED.updated_by
  ", params = list(device_id, title, footer_text, footer_path, footer_mime, who, version, valid_from))
}

# Helper to load device serial numbers
load_device_serials <- function(con, device_id) {
  res <- DBI::dbGetQuery(con, "
    SELECT serial_numbers
    FROM device_layout
    WHERE device_id = $1
  ", params = list(device_id))
  
  if (nrow(res) == 0 || is.null(res$serial_numbers[[1]]) || is.na(res$serial_numbers[[1]])) {
    # Return default serial numbers based on device
    defaults <- list(
      "g1" = list(
        "Cobas u411" = list(label = "Cobas u411", sn = "5637", pattern = "^[0-9]{4,6}$"),
        "PFA" = list(label = "PFA", sn = "00398", pattern = "^[0-9]{5}$"),
        "MC1" = list(label = "MC1", sn = "", pattern = "^[0-9A-Z]{0,10}$"),
        "Multiplate" = list(label = "Multiplate", sn = "310071", pattern = "^[0-9]{6}$")
      ),
      "g2" = list(
        "Euroimmun Analyzer I" = list(label = "Euroimmun Analyzer I", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      "g3" = list(
        "Cobas 8100" = list(label = "Cobas 8100", sn = "", pattern = "^[0-9]{4,10}$")
      ),
      "g4" = list(
        "COBAS Pro I" = list(label = "COBAS Pro I", sn = "", pattern = "^[0-9]{4,10}$")
      ),
      "g5" = list(
        "COBAS Pro II" = list(label = "COBAS Pro II", sn = "", pattern = "^[0-9]{4,10}$")
      ),
      "g6" = list(
        "CS 1" = list(label = "CS 1", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      "g7" = list(
        "Hämatologie" = list(label = "Hämatologie", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      "g8" = list(
        "Hydrasys" = list(label = "Hydrasys", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      "g9" = list(
        "Optilite" = list(label = "Optilite", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      "g10" = list(
        "Phadia 250" = list(label = "Phadia 250", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      "g11" = list(
        "ROTEM Sigma" = list(label = "ROTEM Sigma, Übersichtstabelle Kontrollen", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      #"g12" = list(
      #  "Sysmex XP300 MVZ Onko Ambulanz" = list(label = "Sysmex XP300 MVZ Onko Ambulanz", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      #),
      #"g13" = list(
      #  "Sysmex XP300 MVZ-DEL" = list(label = "Sysmex XP300 MVZ-DEL", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      #),
      #"g14" = list(
      #  "Sysmex XQ-320 Onko-Ambulanz, Kinderambulanz" = list(label = "Sysmex XQ-320 Onko-Ambulanz, Kinderambulanz", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      #),
      "g15" = list(
        "Sysmex XQ-320 ZL" = list(label = "Sysmex XQ-320 ZL", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      "g16" = list(
        "CS 2" = list(label = "CS 2", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      ),
      "g17" = list(
        "Probenannahmeplatz" = list(label = "Probenannahmeplatz", sn = "", pattern = "^[0-9A-Z]{0,15}$")
      )
    )
    
    return(defaults[[device_id]] %||% list())
  }
  
  # Parse JSON from database
  tryCatch({
    parsed <- jsonlite::fromJSON(res$serial_numbers[[1]])
    
    # Ensure the structure is correct (nested lists with label, sn, pattern)
    if (is.list(parsed) && length(parsed) > 0) {
      return(parsed)
    } else {
      # If parsing failed or returned unexpected structure, return defaults
      defaults <- list(
        "g1" = list(
          "Cobas u411" = list(label = "Cobas u411", sn = "5637", pattern = "^[0-9]{4,6}$"),
          "PFA" = list(label = "PFA", sn = "00398", pattern = "^[0-9]{5}$"),
          "MC1" = list(label = "MC1", sn = "", pattern = "^[0-9A-Z]{0,10}$"),
          "Multiplate" = list(label = "Multiplate", sn = "310071", pattern = "^[0-9]{6}$")
        )
      )
      return(defaults[[device_id]] %||% list())
    }
  }, error = function(e) {
    warning("Error parsing serial numbers from database: ", e$message)
    # Return defaults on error
    defaults <- list(
      "g1" = list(
        "Cobas u411" = list(label = "Cobas u411", sn = "5637", pattern = "^[0-9]{4,6}$"),
        "PFA" = list(label = "PFA", sn = "00398", pattern = "^[0-9]{5}$"),
        "MC1" = list(label = "MC1", sn = "", pattern = "^[0-9A-Z]{0,10}$"),
        "Multiplate" = list(label = "Multiplate", sn = "310071", pattern = "^[0-9]{6}$")
      )
    )
    return(defaults[[device_id]] %||% list())
  })
}

# Helper to save device serial numbers
save_device_serials <- function(con, device_id, serials_list, who = NULL) {
  serials_json <- jsonlite::toJSON(serials_list, auto_unbox = TRUE)
  
  DBI::dbExecute(con, "
    INSERT INTO device_layout (device_id, serial_numbers, updated_at, updated_by)
    VALUES ($1, $2::jsonb, NOW(), $3)
    ON CONFLICT (device_id) DO UPDATE
      SET serial_numbers = EXCLUDED.serial_numbers,
          updated_at = NOW(),
          updated_by = EXCLUDED.updated_by
  ", params = list(device_id, serials_json, who))
}

# Helper to validate serial number format
validate_serial_number <- function(serial, pattern, device_name) {
  # Empty serials are allowed
  if (is.null(serial) || !nzchar(serial)) {
    return(list(valid = TRUE, message = ""))
  }
  
  # Check pattern
  if (!grepl(pattern, serial)) {
    return(list(
      valid = FALSE, 
      message = sprintf("Ungültiges Format für %s. Erlaubt: Zahlen und Buchstaben.", device_name)
    ))
  }
  
  return(list(valid = TRUE, message = ""))
}

# Helper to log serial number changes
log_serial_change <- function(con, device_id, device_name, old_serial, new_serial, who) {
  # Only log if there's actually a change
  old_serial <- old_serial %||% ""
  new_serial <- new_serial %||% ""
  
  if (old_serial != new_serial) {
    DBI::dbExecute(con, "
      INSERT INTO serial_number_history (device_id, device_name, old_serial, new_serial, changed_by, changed_at)
      VALUES ($1, $2, $3, $4, $5, NOW())
    ", params = list(device_id, device_name, old_serial, new_serial, who))
  }
}


# Helpers for app-level images (hub header)
load_app_image <- function(con, id = "hub_header") {
  res <- DBI::dbGetQuery(con, "SELECT img_path, img_mime, img_data FROM app_images WHERE id = $1", params = list(id))
  if (nrow(res) == 0) return(list(img_path = NULL, img_mime = NULL, img_data = NULL))
  list(img_path = res$img_path[1], img_mime = res$img_mime[1], img_data = res$img_data[1])
}
save_app_image <- function(con, id = "hub_header", img_path = NULL, img_mime = NULL, who = NULL) {
  # 1.13.0: NULL -> NA. RPostgres verlangt Parameter der Laenge 1; ein NULL
  # fuer img_mime brach das Speichern des Logo-Pfads ab
  # ("Parameter 3 does not have length 1").
  na_chr <- function(x) if (is.null(x)) NA_character_ else as.character(x)[1]
  img_path <- na_chr(img_path); img_mime <- na_chr(img_mime); who <- na_chr(who)
  DBI::dbExecute(con, "
    INSERT INTO app_images (id, img_path, img_mime, updated_at, updated_by)
    VALUES ($1, $2, $3, NOW(), $4)
    ON CONFLICT (id) DO UPDATE
      SET img_path = COALESCE(EXCLUDED.img_path, app_images.img_path),
          img_mime = COALESCE(EXCLUDED.img_mime, app_images.img_mime),
          updated_at = NOW(),
          updated_by = EXCLUDED.updated_by
  ", params = list(id, img_path, img_mime, who))
}

# ---- Bilder hochladen (1.13.0) ----------------------------------------------
# Logo und Geraetebilder werden in der App hochgeladen und als Base64-Text in
# der Datenbank gespeichert (app_images.img_data, device_layout.image_data) --
# kein Dateizugriff auf www/ noetig, kein Bild geht bei einem Update verloren.
# Nur PNG und JPEG (an den ersten Bytes erkannt, nicht an der Endung), max. 1 MB.
IMAGE_MAX_BYTES <- 1024L * 1024L
# Demo (R/08_demo.R setzt TRUE): hochgeladene Bilder nur in der eigenen
# Browser-Sitzung anzeigen, nichts speichern.
IMAGE_SESSION_ONLY <- FALSE
IMAGE_SESSION_NOTE <- paste("Demo: Das Bild wird nur in Ihrem Browser angezeigt und nicht gespeichert.",
                            "Nach dem Neuladen der Seite ist es wieder weg.")

image_mime_of <- function(raw) {
  b <- as.integer(raw)
  if (length(b) >= 8L && identical(b[1:8], c(0x89L, 0x50L, 0x4EL, 0x47L, 0x0DL, 0x0AL, 0x1AL, 0x0AL)))
    return("image/png")
  if (length(b) >= 3L && identical(b[1:3], c(0xFFL, 0xD8L, 0xFFL)))
    return("image/jpeg")
  NA_character_
}

# fileinfo = input$<fileInput>; liefert list(ok, data (Base64), mime, msg).
read_upload_image <- function(fileinfo, max_bytes = IMAGE_MAX_BYTES) {
  fail <- function(msg) list(ok = FALSE, data = NULL, mime = NULL, msg = msg)
  if (is.null(fileinfo) || !NROW(fileinfo)) return(fail("Keine Datei ausgewählt."))
  path <- fileinfo$datapath[1]
  size <- suppressWarnings(file.size(path))
  if (is.na(size) || size <= 0) return(fail("Die Datei ist leer oder nicht lesbar."))
  if (size > max_bytes)
    return(fail(sprintf("Die Datei ist zu groß (%.1f MB). Erlaubt ist höchstens %.0f MB.",
                        size / 1024^2, max_bytes / 1024^2)))
  raw  <- readBin(path, "raw", n = size)
  mime <- image_mime_of(raw)
  if (is.na(mime)) return(fail("Nur PNG- oder JPEG-Bilder sind erlaubt."))
  list(ok = TRUE, data = gsub("[[:space:]]", "", jsonlite::base64_enc(raw)),
       mime = mime, msg = NULL)
}

image_data_uri <- function(data, mime) {
  if (is.null(data) || length(data) != 1L || is.na(data) || !nzchar(data)) return(NULL)
  if (is.null(mime) || length(mime) != 1L || is.na(mime) ||
      !(mime %in% c("image/png", "image/jpeg"))) return(NULL)
  paste0("data:", mime, ";base64,", data)
}

# data = NULL entfernt das hochgeladene Bild (Logo: zurueck zum Standard-Logo).
set_app_image_data <- function(con, id = "hub_header", data = NULL, mime = NULL, who = NULL) {
  na_chr <- function(x) if (is.null(x)) NA_character_ else as.character(x)[1]
  DBI::dbExecute(con, "
    INSERT INTO app_images (id, img_data, img_mime, updated_at, updated_by)
    VALUES ($1, $2, $3, NOW(), $4)
    ON CONFLICT (id) DO UPDATE
      SET img_data = EXCLUDED.img_data,
          img_mime = EXCLUDED.img_mime,
          updated_at = NOW(),
          updated_by = EXCLUDED.updated_by
  ", params = list(id, na_chr(data), na_chr(mime), na_chr(who)))
}

load_device_image <- function(con, device_id) {
  res <- DBI::dbGetQuery(con, "
    SELECT image_data, image_mime, footer_path FROM device_layout WHERE device_id = $1
  ", params = list(device_id))
  if (!NROW(res)) return(list(image_data = NULL, image_mime = NULL, footer_path = NULL))
  list(image_data = res$image_data[1], image_mime = res$image_mime[1],
       footer_path = res$footer_path[1])
}

# Hochgeladenes Geraetebild der Seite "Geraete-Informationen & Bild".
# data = NULL entfernt es (auch einen alten Pfad footer_path aus www/uploads/).
set_device_image <- function(con, device_id, data = NULL, mime = NULL, who = NULL) {
  na_chr <- function(x) if (is.null(x)) NA_character_ else as.character(x)[1]
  if (is.null(data)) {
    DBI::dbExecute(con, "
      UPDATE device_layout
         SET image_data = NULL, image_mime = NULL, footer_path = NULL,
             updated_at = NOW(), updated_by = $2
       WHERE device_id = $1
    ", params = list(device_id, na_chr(who)))
  } else {
    DBI::dbExecute(con, "
      INSERT INTO device_layout (device_id, image_data, image_mime, updated_at, updated_by)
      VALUES ($1, $2, $3, NOW(), $4)
      ON CONFLICT (device_id) DO UPDATE
        SET image_data = EXCLUDED.image_data,
            image_mime = EXCLUDED.image_mime,
            updated_at = NOW(),
            updated_by = EXCLUDED.updated_by
    ", params = list(device_id, na_chr(data), na_chr(mime), na_chr(who)))
  }
}

# Bildquelle fuer <img src>: hochgeladenes Bild, sonst alter Pfad aus www/.
device_image_src <- function(img) {
  uri <- image_data_uri(img$image_data, img$image_mime)
  if (!is.null(uri)) return(uri)
  p <- img$footer_path
  if (length(p) == 1L && !is.na(p) && nzchar(trimws(p))) p else NULL
}
