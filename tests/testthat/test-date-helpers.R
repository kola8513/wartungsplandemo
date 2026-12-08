d <- as.Date

test_that("German date formatting is independent of the OS locale", {
  expect_equal(to_german_date_str("Wednesday, 09. September 2026"),
               "Mittwoch, 09. September 2026")
  expect_equal(format_de_date(d("2026-09-09")), "Mittwoch, 09. September 2026")
  expect_equal(format_de_date(d("2026-09-09"), with_weekday = FALSE), "09. September 2026")
  expect_equal(format_de_short(d("2026-06-03")), "Mi, 03.06.")
  expect_equal(format_de_short(NA), "")
  expect_equal(format_de_datetime(NA), "")
  expect_equal(format_de_datetime(as.POSIXct("2026-09-09 14:05:00", tz = "Europe/Berlin")),
               "09.09.2026 14:05")
})

test_that("Easter and German public holidays are computed correctly", {
  expect_equal(easter_sunday(2024L), d("2024-03-31"))
  expect_equal(easter_sunday(2025L), d("2025-04-20"))
  expect_equal(easter_sunday(2026L), d("2026-04-05"))

  hol <- de_holidays_for_year(2026)
  expect_length(hol, 10)
  expect_true(all(d(c("2026-01-01", "2026-04-03", "2026-04-06", "2026-05-01",
                      "2026-05-14", "2026-05-25", "2026-10-03", "2026-10-31",
                      "2026-12-25", "2026-12-26")) %in% hol))

  expect_equal(is_de_holiday(d(c("2026-12-25", "2026-12-24"))), c(TRUE, FALSE))
  expect_equal(is_de_holiday(d(character())), logical())
})

test_that("workday helpers skip weekends and holidays", {
  expect_equal(is_workday(d(c("2026-10-12", "2026-10-10", "2026-12-25"))),
               c(TRUE, FALSE, FALSE))
  # Fri 25.12.2026 is a holiday, 26.12. a Saturday -> Monday
  expect_equal(shift_to_next_workday(d("2026-12-25")), d("2026-12-28"))
  expect_equal(shift_to_next_workday(d("2026-10-12")), d("2026-10-12"))
  # Monday -> previous Friday, otherwise the day before
  expect_equal(previous_workday(d("2026-10-12")), d("2026-10-09"))
  expect_equal(previous_workday(d("2026-10-14")), d("2026-10-13"))
})

test_that("first workday of month/quarter", {
  expect_equal(first_workday_of_month(d("2026-08-17")), d("2026-08-03")) # 1st is a Saturday
  expect_true(is_first_workday_of_month(d("2026-08-03")))
  expect_false(is_first_workday_of_month(d("2026-08-04")))
  expect_true(is_first_workday_of_quarter(d("2026-10-01")))
  expect_false(is_first_workday_of_quarter(d("2026-09-01"))) # not a quarter start month
  expect_false(is_first_workday_of_quarter(d("2026-10-02")))
})

test_that("next weekday helpers return the date on or after the input", {
  expect_equal(next_monday(d("2026-10-12")), d("2026-10-12"))
  expect_equal(next_monday(d("2026-10-13")), d("2026-10-19"))
  expect_equal(next_wednesday(d("2026-09-09")), d("2026-09-09"))
  expect_equal(next_wednesday(d("2026-09-10")), d("2026-09-16"))
  expect_equal(next_thursday(d("2026-09-10")), d("2026-09-10"))
  expect_equal(next_thursday(d("2026-09-11")), d("2026-09-17"))
})

test_that("wednesday_of_month uses the first Wednesday and avoids holidays", {
  expect_equal(wednesday_of_month(d("2026-05-20")), d("2026-05-06"))
  expect_equal(wednesday_of_month(d("2026-05-20"), which = 2L), d("2026-05-13"))
  # 01.05.2024 and 01.01.2025 are Wednesdays and public holidays -> next day
  expect_equal(wednesday_of_month(d("2024-05-15")), d("2024-05-02"))
  expect_equal(wednesday_of_month(d("2025-01-20")), d("2025-01-02"))
})

test_that("bi-weekly Monday/Wednesday follow ISO week parity", {
  expect_true(is_biweekly_wednesday(d("2026-09-09")))   # KW 37
  expect_false(is_biweekly_wednesday(d("2026-09-16")))  # KW 38
  expect_true(is_biweekly_wednesday(d("2026-09-23")))
  expect_false(is_biweekly_wednesday(d("2026-09-10")))  # not a Wednesday
  expect_equal(next_biweekly_wednesday(d("2026-09-10")), d("2026-09-23"))
  expect_equal(next_biweekly_wednesday(d("2026-09-09")), d("2026-09-09"))

  expect_true(is_biweekly_monday(d("2026-09-14")))      # KW 38 (even)
  expect_false(is_biweekly_monday(d("2026-09-07")))     # KW 37 (odd)
  expect_false(is_biweekly_monday(d("2026-09-15")))     # not a Monday
})

test_that("28-day cycles", {
  expect_true(is_due_28day_cycle(d("2026-09-11"), PHADIA_FRIDAY_ANCHOR))
  expect_true(is_due_28day_cycle(d("2026-10-09"), PHADIA_FRIDAY_ANCHOR))
  expect_false(is_due_28day_cycle(d("2026-09-12"), PHADIA_FRIDAY_ANCHOR))
  expect_false(is_due_28day_cycle(d("2026-09-04"), PHADIA_FRIDAY_ANCHOR)) # before anchor
  expect_true(is_due_28day_cycle(d("2026-09-01"), ANALYZER_TUESDAY_ANCHOR))
  expect_true(is_due_28day_cycle(d("2026-09-09"), COBAS_WEDNESDAY_ANCHOR))

  expect_equal(next_28day_due(d("2026-09-12"), PHADIA_FRIDAY_ANCHOR), d("2026-10-09"))
  expect_equal(next_28day_due(d("2026-09-11"), PHADIA_FRIDAY_ANCHOR), d("2026-09-11"))
  expect_equal(next_28day_due(d("2026-09-01"), PHADIA_FRIDAY_ANCHOR), d("2026-09-11"))

  # A cycle date on a weekend slides forward to Monday
  saturday_anchor <- d("2026-09-12")
  expect_false(is_due_28day_cycle(d("2026-09-12"), saturday_anchor))
  expect_true(is_due_28day_cycle(d("2026-09-14"), saturday_anchor))
  expect_equal(next_28day_due(d("2026-09-12"), saturday_anchor), d("2026-09-14"))
})
