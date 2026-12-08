# Integration test against the test database. Runs only with APP_ENV=test,
# e.g.:  $env:APP_ENV="test"; $env:TEST_DB_NAME="wartungsplan_test"; Rscript tests/testthat.R
# Read-only: it never writes to the database.

test_that("connects to the test database, never production", {
  skip_if_not(exists("APP_ENV") && identical(APP_ENV, "test"),
              "nur mit APP_ENV = \"test\" (Testdatenbank) -- in dieser App-Version noch nicht eingebaut")

  con <- pg_connect_new()
  on.exit(DBI::dbDisconnect(con), add = TRUE)

  info <- DBI::dbGetQuery(con, "SELECT current_database() AS db,
                                       current_setting('TimeZone') AS tz")
  expect_match(info$db, DB_NONPROD_NAME_PATTERN)
  expect_equal(info$db, db_env("DB_NAME"))
  expect_equal(info$tz, "Europe/Berlin")
  expect_equal(DBI::dbGetQuery(con, "SELECT 1 AS x")$x, 1L)
})
