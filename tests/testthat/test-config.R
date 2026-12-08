# R/00_config.R -- version, release history, optional packages.
# (APP_ENV / DEMO_MODE parsing is covered in test-environment.R.)

test_that("APP_VERSION is semantic and matches the newest release entry", {
  expect_match(APP_VERSION, "^[0-9]+[.][0-9]+[.][0-9]+$")
  expect_equal(APP_RELEASES[[1]]$version, APP_VERSION)
  expect_equal(APP_RELEASES[[1]]$date, APP_RELEASE_DATE)
})

test_that("every release entry is complete and well-formed", {
  for (r in APP_RELEASES) {
    expect_setequal(names(r), c("version", "date", "title", "changes"))
    expect_match(r$version, "^[0-9]+[.][0-9]+[.][0-9]+$")
    expect_false(is.na(as.Date(r$date, "%Y-%m-%d")), info = r$version)
    expect_true(nzchar(r$title), info = r$version)
    expect_true(length(r$changes) >= 1, info = r$version)
  }
})

test_that("releases are listed newest first, versions unique", {
  v <- vapply(APP_RELEASES, `[[`, "", "version")
  d <- as.Date(vapply(APP_RELEASES, `[[`, "", "date"))
  expect_false(anyDuplicated(v) > 0)
  expect_identical(order(numeric_version(v), decreasing = TRUE), seq_along(v))
  expect_false(is.unsorted(rev(d)))
})

test_that("HAS_DT detects the DT package (Aenderungsprotokoll table)", {
  # Production: requireNamespace("DT"). A typo here silently degrades the
  # audit log to a plain table.
  expect_identical(HAS_DT, requireNamespace("DT", quietly = TRUE))
  src <- readLines(file.path(APP_ROOT, "R", "00_config.R"), encoding = "UTF-8")
  expect_true(any(grepl('requireNamespace("DT"', src, fixed = TRUE)))
})
