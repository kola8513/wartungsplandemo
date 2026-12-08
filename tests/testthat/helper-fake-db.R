# Fake database for unit tests.
#
# Replaces DBI::dbGetQuery / DBI::dbExecute for the duration of ONE test (via
# testthat::local_mocked_bindings) and records every call. Lets us test what
# the data helpers WOULD write -- statements, parameters, audit entries,
# authors -- without any database. No connection is ever opened, so these
# tests can never touch production.
#
# Usage inside test_that():
#   db <- local_fake_db(select = function(sql, params) data.frame(...))
#   upsert_cell(NULL, "g7", 2L, 5L, "✓ (ab)", "ab", month = 10, year = 2026)
#   expect_length(db_calls(db, "INSERT INTO app_audit_log"), 1)
#
#   select(sql, params) -> data.frame returned by dbGetQuery (default: empty)
#   exec(sql, params)   -> value returned by dbExecute    (default: 1 row)

local_fake_db <- function(select = function(sql, params) data.frame(),
                          exec   = function(sql, params) 1L,
                          env = parent.frame()) {
  db <- new.env(parent = emptyenv())
  db$calls   <- list()
  db$in_exec <- FALSE   # TRUE while dbExecute() is running (see log_event test)
  record <- function(type, sql, params) {
    db$calls[[length(db$calls) + 1L]] <-
      list(type = type, sql = gsub("[[:space:]]+", " ", sql), params = params)
  }
  testthat::local_mocked_bindings(
    dbGetQuery = function(conn, statement, params = NULL, ...) {
      record("query", statement, params)
      select(statement, params)
    },
    dbExecute = function(conn, statement, params = NULL, ...) {
      db$in_exec <- TRUE
      on.exit(db$in_exec <- FALSE)
      p <- params            # forces lazy arguments while "inside" dbExecute
      record("exec", statement, p)
      exec(statement, p)
    },
    .package = "DBI", .env = env
  )
  db
}

# All recorded calls whose SQL contains `pattern` (fixed string).
db_calls <- function(db, pattern = "", type = NULL) {
  Filter(function(cl) grepl(pattern, cl$sql, fixed = TRUE) &&
           (is.null(type) || identical(cl$type, type)), db$calls)
}

# Parameters of audit-log inserts as a list of named lists, in call order.
# Order of the INSERT in log_event(): username, user_role, action, entity_type,
# entity_id, device_id, task_name, ref_date, row_index, old_value, new_value,
# details, session_id, client_ip, app_version.
audit_rows <- function(db) {
  nm <- c("username", "user_role", "action", "entity_type", "entity_id",
          "device_id", "task_name", "ref_date", "row_index", "old_value",
          "new_value", "details", "session_id", "client_ip", "app_version")
  lapply(db_calls(db, "INSERT INTO app_audit_log"),
         function(cl) setNames(lapply(cl$params, function(x) x), nm))
}

# Fills the audit task-name cache so audit_task_name() needs no database.
local_task_cache <- function(device_id = "g7", env = parent.frame()) {
  assign(device_id, create_initial_table(device_id), envir = .audit_task_cache)
  withr::defer(audit_clear_task_cache(device_id), envir = env)
  invisible(get(device_id, envir = .audit_task_cache))
}

# Temporarily replaces one of the app's own functions (they live in the
# environment the modules were sourced into, not in a package, so
# local_mocked_bindings() cannot reach them).
local_app_binding <- function(name, value, env = parent.frame()) {
  home <- environment(pg_con)
  old <- get(name, envir = home)
  assign(name, value, envir = home)
  withr::defer(assign(name, old, envir = home), envir = env)
}
