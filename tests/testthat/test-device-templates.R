# R/04_device_templates.R -- per-device task templates.
# Stored plans are keyed by row position, so the SHAPE of every template is
# part of the contract: these tests catch accidental row insertions.

DEVICES <- paste0("g", 1:17)

test_that("every template has Header, Task and day columns 1..31", {
  for (id in c(DEVICES, list(NULL))) {
    df <- build_initial_table(id)
    lbl <- if (is.null(id)) "default" else id
    expect_s3_class(df, "data.frame")
    expect_identical(names(df), c("Header", "Task", as.character(1:31)), info = lbl)
    expect_gt(nrow(df), 1)
    expect_true(all(vapply(df, is.character, logical(1))), info = lbl)
    expect_true(all(as.matrix(df[, as.character(1:31)]) == ""), info = lbl)
  }
})

test_that("each template starts with a section header, rows are header XOR task", {
  for (id in DEVICES) {
    df <- build_initial_table(id)
    expect_true(nzchar(df$Header[1]), info = id)
    both <- nzchar(df$Header) & nzchar(df$Task)
    expect_false(any(both), info = paste(id, "rows with header AND task:",
                                         paste(which(both), collapse = ",")))
  }
})

test_that("templates contain at least one known schedule header", {
  for (id in DEVICES) {
    hdr <- unique(trimws(build_initial_table(id)$Header))
    expect_true(any(hdr %in% SCHEDULE_HEADER_NAMES), info = id)
  }
})

test_that("headers have no encoding damage (umlauts intact, no '?')", {
  for (id in DEVICES) {
    txt <- c(build_initial_table(id)$Header, build_initial_table(id)$Task)
    expect_true(all(validUTF8(txt)), info = id)
    expect_false(any(grepl("T?glich|W?chentlich", txt, fixed = TRUE)), info = id)
  }
})

test_that("Pro I and Pro II share the same structure", {
  expect_identical(dim(build_initial_table("g4")), dim(build_initial_table("g5")))
})

test_that("g17 lists the printer check per shift (TD and ND)", {
  t17 <- build_initial_table("g17")$Task
  expect_true(G17_DRUCKER_TD %in% t17)
  expect_true(G17_DRUCKER_ND %in% t17)
  expect_false(G17_DRUCKER_OLD_HEADER %in% build_initial_table("g17")$Header)
})

test_that("create_initial_table caches, and callers cannot change the cache", {
  a <- create_initial_table("g7")
  expect_identical(a, build_initial_table("g7"))
  a$Task[2] <- "veraendert"
  expect_false(identical(create_initial_table("g7")$Task[2], "veraendert"))
})
