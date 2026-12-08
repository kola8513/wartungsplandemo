# These tests cover the planned APP_ENV / DEMO_MODE switch (see CLAUDE.md,
# "Planned work"). The current app (v1.7.x) does not have it yet, so the file
# is skipped until 00_config.R defines APP_ENV.
skip_if_not(any(grepl("^APP_ENV <-", readLines(file.path(APP_ROOT, "R", "00_config.R"),
                                              encoding = "UTF-8"))),
            "APP_ENV ist in dieser App-Version noch nicht eingebaut (geplant)")

# Sets (value) or unsets (NA) env vars while evaluating `code`, then restores them.
with_envvars <- function(vars, code) {
  old <- Sys.getenv(names(vars), unset = NA)
  apply_vars <- function(v) for (n in names(v))
    if (is.na(v[[n]])) Sys.unsetenv(n) else do.call(Sys.setenv, as.list(v[n]))
  on.exit(apply_vars(old))
  apply_vars(vars)
  force(code)
}

# Sources 00_config.R and 03_database.R into a fresh environment under `vars`,
# so APP_ENV/DEMO_MODE are parsed as at app start.
load_config <- function(vars) with_envvars(vars, {
  env <- new.env()
  for (f in c("00_config.R", "03_database.R"))
    sys.source(file.path(APP_ROOT, "R", f), envir = env, keep.source = FALSE)
  env
})

DB_VARS <- c(DB_NAME = "postgresdb", DB_HOST = "h", DB_USER = "u", DB_PASSWORD = "p")

test_that("without APP_ENV/DEMO_MODE the app runs as production", {
  env <- load_config(c(APP_ENV = NA, DEMO_MODE = NA))
  expect_equal(env$APP_ENV, "production")
  expect_true(env$is_production())
  expect_false(env$is_demo_mode())
})

test_that("APP_ENV is normalised and validated", {
  expect_equal(load_config(c(APP_ENV = " Test ", DEMO_MODE = NA))$APP_ENV, "test")
  expect_error(load_config(c(APP_ENV = "staging", DEMO_MODE = NA)), "Unbekannte APP_ENV")
})

test_that("DEMO_MODE is only allowed outside production", {
  expect_true(load_config(c(APP_ENV = "test", DEMO_MODE = "true"))$is_demo_mode())
  expect_false(load_config(c(APP_ENV = "test", DEMO_MODE = "no"))$is_demo_mode())
  expect_error(load_config(c(APP_ENV = NA, DEMO_MODE = "1")), "nicht erlaubt")
})

test_that("production ignores TEST_DB_* and connects as before", {
  prod <- load_config(c(APP_ENV = NA, DEMO_MODE = NA))
  with_envvars(c(DB_VARS, TEST_DB_NAME = "wartungsplan_test"), {
    expect_equal(prod$db_env("DB_NAME"), "postgresdb")
    expect_true(prod$check_db_env())
  })
})

test_that("test prefers TEST_DB_* and falls back to DB_*", {
  test <- load_config(c(APP_ENV = "test", DEMO_MODE = NA))
  with_envvars(c(DB_VARS, TEST_DB_NAME = "wartungsplan_test"), {
    expect_equal(test$db_env("DB_NAME"), "wartungsplan_test")
    expect_equal(test$db_env("DB_HOST"), "h")
    expect_true(test$check_db_env())
  })
})

test_that("non-production refuses a production-named database", {
  test <- load_config(c(APP_ENV = "test", DEMO_MODE = NA))
  with_envvars(c(DB_VARS, TEST_DB_NAME = NA),
               expect_error(test$check_db_env(), "verweigert"))
})
