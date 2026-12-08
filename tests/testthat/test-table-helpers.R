# R/07_table_helpers.R -- overlay and the Monatsuebersicht grid settings.

small_plan <- function() {
  df <- create_initial_table("g7")
  df
}
task_rows <- function(df) which(!nzchar(df$Header))
cells <- function(df, user = "ab", ...) {
  rh <- cells_readonly_for_headers(df, user, ...)
  rh$x$cell %||% list()
}
cell_at <- function(cfg, row0, col0)
  Filter(function(x) identical(as.integer(x$row), as.integer(row0)) &&
                     identical(as.integer(x$col), as.integer(col0)), cfg)

cs <- function(row, day, value, who, at = "2026-10-03 08:00:00")
  data.frame(row_index = row, day = day, value_text = value, updated_by = who,
             updated_at = at, stringsAsFactors = FALSE)

test_that("overlay writes values into task rows only", {
  df <- small_plan()
  r <- task_rows(df)[1]
  st <- rbind(cs(r, 3, "✓ (ab)", "ab"), cs(1, 3, "X", "ab"), cs(9999, 3, "X", "ab"))
  out <- overlay_for_render(df, st)
  expect_equal(out[r, "3"], "✓ (ab)")
  expect_equal(out[1, "3"], "")          # header row untouched
  expect_identical(names(out)[1:2], c("Header", "Task"))
})

test_that("export overlay replaces the checkmark for the PDF", {
  df <- small_plan(); r <- task_rows(df)[1]
  out <- build_overlayed_table(df, cs(r, 3, "✓ (ab)", "ab"))
  expect_equal(out[r, "3"], "X (ab)")
})

test_that("column headers show day and German weekday", {
  rh <- cells_readonly_for_headers(small_plan(), "ab", cs(1, 1, "", "")[0, ],
                                   month = 10, year = 2026)
  h <- rh$x$colHeaders
  expect_equal(h[1], "Aufgabe")
  expect_length(h, 32)
  expect_match(h[2], "^1<br>.*>Do</span>$")    # 01.10.2026 = Thursday
  expect_match(h[4], "#c62828.*>Sa<")           # weekend in red
})

test_that("header rows are read-only, using 0-based row/col indices", {
  df <- small_plan()
  cfg <- cells(df, cell_status_df = cs(1, 1, "", "")[0, ], month = 10, year = 2026)
  hdr <- which(nzchar(df$Header))
  for (r in hdr) {
    x <- cell_at(cfg, r - 1L, 1L)      # day "1" is column 1 (Aufgabe is 0)
    expect_length(x, 1)
    expect_true(isTRUE(x[[1]]$readOnly))
  }
  # no cell entry points beyond the table
  expect_true(all(vapply(cfg, function(x) x$row < nrow(df) && x$col <= 31, TRUE)))
})

test_that("invalid days (e.g. 31 in November) are locked with a note", {
  df <- small_plan(); r <- task_rows(df)[1]
  cfg <- cells(df, cell_status_df = cs(1, 1, "", "")[0, ],
               invalid_days = calc_invalid_days(2026, 11), month = 11, year = 2026)
  x <- cell_at(cfg, r - 1L, 31L)
  expect_true(isTRUE(x[[1]]$readOnly))
  expect_match(x[[1]]$comment$value, "Ungültig")
})

test_that("other users' entries are locked for users but not for admins", {
  df <- small_plan(); r <- task_rows(df)[1]
  st <- rbind(cs(r, 5, "✓ (cd)", "cd"), cs(r, 6, "✓ (ab)", "ab"))
  cfg <- cells(df, "ab", cell_status_df = st, month = 10, year = 2026)
  expect_true(isTRUE(cell_at(cfg, r - 1L, 5L)[[1]]$readOnly))
  expect_length(cell_at(cfg, r - 1L, 6L), 0)       # own entry stays editable
  cfg_admin <- cells(df, "ad", cell_status_df = st, role = "admin",
                     month = 10, year = 2026)
  expect_length(cell_at(cfg_admin, r - 1L, 5L), 0)
})

test_that("read_only_all locks the whole grid", {
  rh <- cells_readonly_for_headers(small_plan(), "ab", cs(1, 1, "", "")[0, ],
                                   month = 10, year = 2026, read_only_all = TRUE)
  expect_true(isTRUE(rh$x$readOnly))
})

test_that("remarks and authors end up in the cell hover text", {
  df <- small_plan(); r <- task_rows(df)[1]
  rem <- data.frame(row_index = r, day = 4, remark_text = "Reagenz leer",
                    option_code = "NE", updated_by = "ab", stringsAsFactors = FALSE)
  rh <- cells_readonly_for_headers(df, "ab", cs(r, 4, "NE", "ab"),
                                   month = 10, year = 2026, remarks_df = rem)
  js <- paste(unlist(lapply(rh$x$columns, `[[`, "renderer")), collapse = "\n")
  expect_match(js, "Bemerkung von ab: [NE] Reagenz leer", fixed = TRUE)
  expect_match(js, "von ab", fixed = TRUE)
  # JS newline must reach the browser as the two characters backslash + n
  expect_false(grepl("title + '\n'", js, fixed = TRUE))
})
