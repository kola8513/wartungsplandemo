# R/02_theme.R -- house colours and the fresh theme.

test_that("house colours are valid hex colours", {
  for (col in c(DARK_BLUE, MID_TEAL, LIGHT_BG))
    expect_match(col, "^#[0-9A-Fa-f]{6}$")
  expect_equal(toupper(DARK_BLUE), "#003B73")
})

test_that("apptheme is a CSS theme object that uses the house colours", {
  expect_s3_class(apptheme, "css")
  css <- paste(as.character(apptheme), collapse = "\n")
  expect_true(nzchar(css))
  expect_match(tolower(css), tolower(DARK_BLUE), fixed = TRUE)
})
