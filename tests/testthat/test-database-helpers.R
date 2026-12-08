# R/03_database.R -- pure helpers and the shared-connection logic.
# No real database: pg_connect_new() and DBI calls are mocked.

test_that("safe_equal treats NULL as never equal", {
  expect_true(safe_equal("a", "a"))
  expect_false(safe_equal("a", "b"))
  expect_false(safe_equal(NULL, NULL))
  expect_false(safe_equal(NULL, "a"))
  expect_false(safe_equal(1L, 1))   # identical(): type matters
})

test_that("validate_serial_number accepts empty and matching serials", {
  pat <- "^[A-Za-z0-9]+$"
  expect_true(validate_serial_number("", pat, "XN")$valid)
  expect_true(validate_serial_number(NULL, pat, "XN")$valid)
  expect_true(validate_serial_number("AB123", pat, "XN")$valid)
  bad <- validate_serial_number("AB 12-3", pat, "Sysmex XN")
  expect_false(bad$valid)
  expect_match(bad$message, "Sysmex XN", fixed = TRUE)
})

test_that("has_column asks information_schema with bound parameters", {
  db <- local_fake_db(select = function(sql, params)
    if (identical(params[[2]], "updated_by")) data.frame(x = 1) else data.frame())
  expect_true(has_column(NULL, "device_task_remark", "updated_by"))
  expect_false(has_column(NULL, "device_task_remark", "nope"))
  cl <- db_calls(db, "information_schema.columns")
  expect_length(cl, 2)
  expect_equal(cl[[1]]$params, list("device_task_remark", "updated_by"))
})

test_that("pg_con reuses one live connection and dbDisconnect keeps it open", {
  old <- .pg_shared$con; on.exit(.pg_shared$con <- old)
  .pg_shared$con <- NULL
  opened <- 0L; closed <- 0L
  # The app's own dbDisconnect() wrapper, captured before DBI is mocked
  # (the mock would otherwise shadow it in the test environment).
  app_disconnect <- get("dbDisconnect", envir = environment(pg_con))
  local_app_binding("pg_connect_new", function() {
    opened <<- opened + 1L; structure(list(id = opened), class = "fake_con") })
  local_mocked_bindings(
    dbIsValid    = function(dbObj, ...) TRUE,
    dbGetQuery   = function(conn, statement, ...) data.frame(x = 1),
    dbDisconnect = function(conn, ...) { closed <<- closed + 1L; TRUE },
    .package = "DBI")
  withr::local_envvar(DB_SHARED_CONNECTION = "1")

  c1 <- pg_con(); c2 <- pg_con()
  expect_identical(c1, c2)
  expect_equal(opened, 1L)
  app_disconnect(c1)
  expect_equal(closed, 0L)              # shared connection stays open
  app_disconnect(structure(list(id = 99), class = "fake_con"))
  expect_equal(closed, 1L)              # any other connection is closed
})

test_that("pg_con replaces a dead shared connection", {
  old <- .pg_shared$con; on.exit(.pg_shared$con <- old)
  .pg_shared$con <- structure(list(id = 0), class = "fake_con")
  local_app_binding("pg_connect_new", function()
    structure(list(id = 1), class = "fake_con"))
  local_mocked_bindings(
    dbIsValid    = function(dbObj, ...) FALSE,
    dbDisconnect = function(conn, ...) TRUE,
    .package = "DBI")
  withr::local_envvar(DB_SHARED_CONNECTION = "1")
  expect_equal(pg_con()$id, 1)
  expect_equal(.pg_shared$con$id, 1)
})

test_that("DB_SHARED_CONNECTION=0 opens a fresh connection each time", {
  old <- .pg_shared$con; on.exit(.pg_shared$con <- old)
  .pg_shared$con <- NULL
  n <- 0L
  local_app_binding("pg_connect_new", function() {
    n <<- n + 1L; structure(list(id = n), class = "fake_con") })
  withr::local_envvar(DB_SHARED_CONNECTION = "0")
  expect_false(identical(pg_con(), pg_con()))
  expect_null(.pg_shared$con)
})
