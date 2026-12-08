d <- as.Date

test_that("%||% falls back for NULL, empty and NA values", {
  expect_equal(NULL %||% "x", "x")
  expect_equal(character(0) %||% "x", "x")
  expect_equal(NA %||% "x", "x")
  expect_equal("a" %||% "x", "a")
  expect_equal(c("a", "b") %||% "x", c("a", "b"))
})

test_that("order_cols puts meta columns first, then days 1..31, then the rest", {
  df <- data.frame(`10` = 1, Task = "t", `2` = 2, Extra = 3, Header = "h", check.names = FALSE)
  expect_equal(names(order_cols(df)), c("Header", "Task", "2", "10", "Extra"))
})

test_that("calc_invalid_days returns the day numbers missing from the month", {
  expect_equal(calc_invalid_days(2026, 2), 29:31)
  expect_equal(calc_invalid_days(2024, 2), 30:31)   # leap year
  expect_equal(calc_invalid_days(2026, 4), 31L)
  expect_length(calc_invalid_days(2026, 12), 0)     # December rolls into next year
  expect_length(calc_invalid_days(2026, 1), 0)
})

test_that("task state class and placeholder follow the done / not-done flow", {
  expect_equal(task_state_class(TRUE, ""), "state-done")
  expect_equal(task_state_class(TRUE, "NE"), "state-done")
  expect_equal(task_state_class(FALSE, "NE (Nicht erledigt)"), "state-notdone")
  expect_equal(task_state_class(FALSE, ""), "state-open")
  expect_equal(task_state_class(FALSE, NULL), "state-open")

  expect_match(task_remark_placeholder("state-done"), "Erledigung")
  expect_match(task_remark_placeholder("state-notdone"), "Grund")
  expect_equal(task_remark_placeholder("state-open"), "Bemerkung ...")
})

test_that("task reason choices start with the prompt, followed by all options", {
  ch <- task_reason_choices()
  expect_length(ch, length(TASK_OPTIONS) + 1L)
  expect_equal(unname(ch[1]), "")
  expect_equal(names(ch)[1], TASK_REASON_PROMPT)
  expect_equal(unname(ch[-1]), TASK_OPTIONS)
})

test_that("every task option code has a meaning", {
  codes <- sub("\\s.*$", "", TASK_OPTIONS)
  expect_true(all(codes %in% names(OPTION_MEANINGS)))
})

test_that("option_full_label expands known codes and keeps unknown ones", {
  expect_equal(option_full_label("NE"), "NE \u2013 Nicht erledigt")
  expect_equal(option_full_label(" WE "), "WE \u2013 Wochenende")
  expect_equal(option_full_label("XYZ"), "XYZ")
  expect_equal(option_full_label(""), "")
  expect_equal(option_full_label(NULL), "")
})

test_that("replacement tasks are detected and the period is parsed", {
  expect_true(is_last_replaced_task("Filter wechseln, zuletzt getauscht am:"))
  expect_true(is_last_replaced_task("ZULETZT  GETAUSCHT AM :"))
  expect_false(is_last_replaced_task("Abfall entleeren"))
  expect_false(is_last_replaced_task(NA))
  expect_false(is_last_replaced_task(NULL))

  expect_equal(extract_replacement_months("Filter alle 2 Monate wechseln"), 2L)
  expect_equal(extract_replacement_months("alle 12 Monate"), 12L)
  expect_true(is.na(extract_replacement_months("Filter wechseln")))
  expect_true(is.na(extract_replacement_months(NA)))
})

test_that("replacement_next_due is the first workable Wednesday of the target month", {
  # 15.01.2026 + 2 months -> March 2026, first Wednesday = 04.03.2026
  expect_equal(replacement_next_due(d("2026-01-15"), 2), d("2026-03-04"))
  # year rollover: 20.11.2026 + 3 months -> February 2027, first Wednesday = 03.02.2027
  expect_equal(replacement_next_due(d("2026-11-20"), 3), d("2027-02-03"))
  # first Wednesday is a holiday (01.05.2024) -> Thursday 02.05.2024
  expect_equal(replacement_next_due(d("2024-03-10"), 2), d("2024-05-02"))

  expect_true(is.na(replacement_next_due(NA, 2)))
  expect_true(is.na(replacement_next_due(d("2026-01-15"), NA)))
  expect_true(is.na(replacement_next_due(d("2026-01-15"), 0)))
})

test_that("snap_to_working_wednesday stays in the month and avoids holidays", {
  expect_equal(snap_to_working_wednesday(d("2026-09-09")), d("2026-09-09")) # already Wednesday
  expect_equal(snap_to_working_wednesday(d("2026-09-10")), d("2026-09-16")) # next Wednesday
  expect_equal(snap_to_working_wednesday(d("2026-09-30")), d("2026-09-30")) # 30.09.2026 is a Wednesday
  expect_equal(snap_to_working_wednesday(d("2026-10-30")), d("2026-10-28")) # next one is in November
  expect_equal(snap_to_working_wednesday(d("2024-05-01")), d("2024-05-02")) # Wednesday holiday
  expect_true(is.na(snap_to_working_wednesday(NA)))
})

test_that("device templates are well-formed and cached", {
  tpl <- create_initial_table("g1")
  expect_s3_class(tpl, "data.frame")
  expect_equal(names(tpl), c("Header", "Task", as.character(1:31)))
  expect_gt(nrow(tpl), 1)

  default_tpl <- create_initial_table()
  expect_equal(names(default_tpl), names(tpl))

  # modifying a returned copy must not corrupt the cached template
  tpl$Task[1] <- "CHANGED"
  expect_false(identical(create_initial_table("g1")$Task[1], "CHANGED"))
})

test_that("overlay helpers write cell values only into task rows", {
  df <- data.frame(Header = c("T\u00e4glich", "", ""), Task = c("", "A", "B"),
                   matrix("", nrow = 3, ncol = 31, dimnames = list(NULL, as.character(1:31))),
                   check.names = FALSE, stringsAsFactors = FALSE)
  status <- data.frame(row_index = c(1L, 2L, 3L, 9L), day = c(1L, 5L, 31L, 2L),
                       value_text = c("X", "OK", "WE", "nope"), stringsAsFactors = FALSE)

  for (fn in list(overlay_for_render, build_overlayed_table)) {
    out <- fn(df, status)
    expect_equal(out[1, "1"], "")      # header row is protected
    expect_equal(out[2, "5"], "OK")
    expect_equal(out[3, "31"], "WE")   # row 9 is out of range and ignored
    expect_equal(nrow(out), 3)
    expect_equal(names(out)[1:2], c("Header", "Task"))
  }

  empty <- status[0, ]
  expect_equal(overlay_for_render(df, empty), order_cols(df))
})
