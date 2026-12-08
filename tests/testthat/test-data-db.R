# R/05_data_helpers.R -- write paths (cells, remarks, audit log) against the
# fake database from helper-fake-db.R. Nothing here opens a connection.

# First template row of g7 that is a task (not a section header).
g7_task_row <- function() {
  df <- create_initial_table("g7")
  i <- which(nzchar(df$Task) & !nzchar(df$Header))[1]
  sec <- rev(df$Header[seq_len(i)][nzchar(df$Header[seq_len(i)])])[1]
  list(row = i, task = df$Task[i], section = sec)
}

# A select() for the fake DB: the stored cell value / remark before the call.
stored <- function(cell = NULL, remark = NULL) function(sql, params) {
  if (grepl("FROM device_cell_status", sql) && !is.null(cell))
    return(data.frame(value_text = cell, stringsAsFactors = FALSE))
  if (grepl("FROM device_task_remark", sql) && !is.null(remark))
    return(as.data.frame(remark, stringsAsFactors = FALSE))
  data.frame()
}

# ---- audit_task_name --------------------------------------------------------

test_that("audit_task_name labels tasks, section headers and bad rows", {
  local_task_cache("g7")
  t <- g7_task_row()
  expect_equal(audit_task_name(NULL, "g7", t$row),
               paste0(t$section, " → ", t$task))
  expect_equal(audit_task_name(NULL, "g7", 1L),
               paste0("[Abschnitt] ", create_initial_table("g7")$Header[1]))
  expect_true(is.na(audit_task_name(NULL, "g7", 9999L)))
  expect_true(is.na(audit_task_name(NULL, "g7", "x")))
  expect_true(is.na(audit_task_name(NULL, "", 2L)))
})

# ---- log_event --------------------------------------------------------------

test_that("log_event writes one audit row with the app version", {
  db <- local_fake_db()
  log_event(NULL, "test.aktion", entity_type = "x", device_id = "g7",
            ref_date = "2026-10-03", row_index = "5", who = "ab", role = "user")
  a <- audit_rows(db)
  expect_length(a, 1)
  expect_equal(a[[1]]$action, "test.aktion")
  expect_equal(a[[1]]$username, "ab")
  expect_equal(a[[1]]$ref_date, "2026-10-03")
  expect_identical(a[[1]]$row_index, 5L)
  expect_equal(a[[1]]$app_version, APP_VERSION)
  expect_true(is.na(a[[1]]$session_id))
})

test_that("log_event truncates very long values", {
  db <- local_fake_db()
  log_event(NULL, "x", details = strrep("a", 2500))
  d <- audit_rows(db)[[1]]$details
  expect_lt(nchar(d), 2100)
  expect_match(d, "[gekuerzt]", fixed = TRUE)
})

test_that("log_event never breaks the caller when the insert fails", {
  local_fake_db(exec = function(sql, params) stop("DB weg"))
  expect_message(res <- log_event(NULL, "x"), "AUDIT-FEHLER")
  expect_true(res)
})

test_that("audit task name is computed BEFORE the audit insert runs", {
  # Regression (fixed in production 1.7.1): params = list(...) inside
  # dbExecute() is lazy, so audit_task_name() -- itself a DB query -- ran while
  # the INSERT was already executing on the shared connection. Entries were
  # lost. The params must be built before dbExecute() is called.
  local_task_cache("g7")
  db <- local_fake_db(select = stored(cell = ""))
  seen <- logical()
  real <- audit_task_name
  local_app_binding("audit_task_name", function(...) {
    seen <<- c(seen, db$in_exec); real(...) })
  t <- g7_task_row()
  upsert_cell(NULL, "g7", t$row, 3L, "✓ (ab)", "ab", month = 10, year = 2026)
  expect_length(seen, 1)
  expect_false(seen, label = "audit_task_name() ran inside dbExecute()")
})

# ---- upsert_cell ------------------------------------------------------------

test_that("upsert_cell: new tick is stored, closes open NE, is audited", {
  local_task_cache("g7")
  t <- g7_task_row()
  db <- local_fake_db(select = stored(cell = ""))
  upsert_cell(NULL, "g7", t$row, 3L, "✓ (ab)", "ab", month = 10, year = 2026)

  ins <- db_calls(db, "INSERT INTO device_cell_status")
  expect_length(ins, 1)
  expect_equal(ins[[1]]$params, list("g7", t$row, 3L, 10L, 2026L, "✓ (ab)", "ab"))
  ne <- db_calls(db, "UPDATE device_task_remark")
  expect_length(ne, 1)
  expect_match(ne[[1]]$sql, "option_code ?= ?'NE'")

  a <- audit_rows(db)
  expect_length(a, 1)
  expect_equal(a[[1]]$action, "eintrag.neu")
  expect_equal(a[[1]]$entity_id, sprintf("Zeile %d | 03.10.2026", t$row))
  expect_equal(a[[1]]$ref_date, "2026-10-03")
  expect_equal(a[[1]]$old_value, "")
  expect_equal(a[[1]]$new_value, "✓ (ab)")
  expect_equal(a[[1]]$task_name, paste0(t$section, " → ", t$task))
})

test_that("upsert_cell: re-saving the same value writes no audit row", {
  local_task_cache("g7")
  db <- local_fake_db(select = stored(cell = "✓ (ab)"))
  upsert_cell(NULL, "g7", 2L, 3L, "✓ (ab)", "ab", month = 10, year = 2026)
  expect_length(audit_rows(db), 0)
})

test_that("upsert_cell: changed value is audited as change; NE keeps NE open", {
  local_task_cache("g7")
  db <- local_fake_db(select = stored(cell = "✓ (ab)"))
  upsert_cell(NULL, "g7", 2L, 3L, "NE", "cd", month = 10, year = 2026)
  a <- audit_rows(db)
  expect_equal(a[[1]]$action, "eintrag.geaendert")
  expect_equal(a[[1]]$old_value, "✓ (ab)")
  expect_length(db_calls(db, "UPDATE device_task_remark"), 0)
})

# ---- delete_cell_if_owner ---------------------------------------------------

test_that("non-admins can only delete their own entries", {
  local_task_cache("g7")
  db <- local_fake_db(select = stored(cell = "✓ (ab)"),
                      exec = function(sql, params) 0L)   # not the owner
  n <- delete_cell_if_owner(NULL, "g7", 2L, 3L, "cd", month = 10, year = 2026)
  del <- db_calls(db, "DELETE FROM device_cell_status")
  expect_match(del[[1]]$sql, "updated_by=$6", fixed = TRUE)
  expect_equal(del[[1]]$params[[6]], "cd")
  expect_equal(n, 0L)
  expect_length(audit_rows(db), 0)
})

test_that("admins delete any entry and the audit row says so", {
  local_task_cache("g7")
  db <- local_fake_db(select = stored(cell = "✓ (ab)"))
  delete_cell_if_owner(NULL, "g7", 2L, 3L, "ad", is_admin = TRUE,
                       month = 10, year = 2026)
  del <- db_calls(db, "DELETE FROM device_cell_status")
  expect_false(grepl("updated_by", del[[1]]$sql))
  a <- audit_rows(db)[[1]]
  expect_equal(a$action, "eintrag.geloescht")
  expect_equal(a$user_role, "admin")
  expect_equal(a$details, "durch Administrator")
  expect_equal(a$old_value, "✓ (ab)")
})

# ---- upsert_remark ----------------------------------------------------------

test_that("new NE remark is stored and audited with the NE hint", {
  local_task_cache("g7")
  db <- local_fake_db()
  upsert_remark(NULL, "g7", 2L, as.Date("2026-10-03"), " Reagenz leer ", "NE", "ab")
  ins <- db_calls(db, "INSERT INTO device_task_remark")
  expect_length(ins, 1)
  expect_equal(ins[[1]]$params, list("g7", 2L, "2026-10-03", "Reagenz leer", "NE", "ab"))
  a <- audit_rows(db)[[1]]
  expect_equal(a$action, "bemerkung.neu")
  expect_equal(a$new_value, "NE Reagenz leer")
  expect_match(a$details, "Nicht erledigt")
})

test_that("emptying a remark deletes it and audits the deletion", {
  local_task_cache("g7")
  db <- local_fake_db(select = stored(remark = list(remark_text = "alt", option_code = "sB")))
  upsert_remark(NULL, "g7", 2L, as.Date("2026-10-03"), "", NULL, "ab")
  expect_length(db_calls(db, "DELETE FROM device_task_remark"), 1)
  expect_length(db_calls(db, "INSERT INTO device_task_remark"), 0)
  a <- audit_rows(db)[[1]]
  expect_equal(a$action, "bemerkung.geloescht")
  expect_equal(a$old_value, "sB alt")
})

test_that("re-saving an unchanged remark keeps the original author", {
  # Regression (fixed in production 1.7.1): pre-filled inputs re-fire in Shiny
  # and re-saved the remark with the CURRENT user's initials.
  local_task_cache("g7")
  db <- local_fake_db(select = stored(remark = list(remark_text = "Reagenz leer",
                                                    option_code = "NE",
                                                    updated_by = "ab")))
  upsert_remark(NULL, "g7", 2L, as.Date("2026-10-03"), "Reagenz leer", "NE", "xy")
  expect_length(db_calls(db, "INSERT INTO device_task_remark"), 0)
  expect_length(audit_rows(db), 0)
})

test_that("comment auto-save with keep_option = TRUE keeps a stored NE", {
  # Regression (fixed in production 1.7.1): saving only the comment text
  # dropped the reason code "NE".
  local_task_cache("g7")
  db <- local_fake_db(select = stored(remark = list(remark_text = "alt",
                                                    option_code = "NE",
                                                    updated_by = "ab")))
  upsert_remark(NULL, "g7", 2L, as.Date("2026-10-03"), "neu", NULL, "ab",
                keep_option = TRUE)
  ins <- db_calls(db, "INSERT INTO device_task_remark")
  expect_length(ins, 1)
  expect_equal(ins[[1]]$params[[5]], "NE")
})
