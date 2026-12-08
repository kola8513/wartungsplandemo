# R/06_pdf_helpers.R -- PDF export (base graphics, no LaTeX).

# cairo_pdf compresses its page objects, so pages cannot be counted in the
# raw bytes. Instead we count the plot.new() calls (one per page).
local_page_counter <- function(env = parent.frame()) {
  n <- new.env(); n$pages <- 0L
  real <- graphics::plot.new
  local_mocked_bindings(plot.new = function() { n$pages <- n$pages + 1L; real() },
                        .package = "graphics", .env = env)
  n
}

render <- function(df, ...) {
  f <- withr::local_tempfile(fileext = ".pdf", .local_envir = parent.frame())
  render_wartungsplan_pdf(f, df, "Hämatologie (g7)", "Oktober 2026",
                          as.Date("2026-10-19"), sel_month = 10, sel_year = 2026,
                          ...)
  f
}

test_that("an empty plan renders to a valid PDF", {
  f <- render(order_cols(create_initial_table("g7")))
  expect_true(file.exists(f))
  expect_gt(file.size(f), 1000)
  expect_identical(readBin(f, "raw", 5), charToRaw("%PDF-"))
})

test_that("a filled plan with serials, footer and initials renders", {
  df <- create_initial_table("g7")
  r <- which(!nzchar(df$Header))[1:3]
  st <- data.frame(row_index = r, day = c(1, 2, 3),
                   value_text = "✓ (ab)", updated_by = "ab",
                   stringsAsFactors = FALSE)
  out <- build_overlayed_table(df, st)
  f <- render(out, serials = list(XN = list(sn = "AB123"), DI = list(sn = "")), footer_text = "Fußzeile",
              version_str = APP_VERSION, option_meanings = OPTION_MEANINGS,
              initials_df = data.frame(initials = "ab", name = "Demo Person"))
  expect_identical(readBin(f, "raw", 5), charToRaw("%PDF-"))
})

test_that("long plans continue on extra pages instead of being cut", {
  df <- create_initial_table("g7")
  one <- local({ cnt <- local_page_counter(); render(df); cnt$pages })
  six <- local({ cnt <- local_page_counter()
                 render(do.call(rbind, rep(list(df), 6))); cnt$pages })
  expect_gte(one, 1L)
  expect_gt(six, one)
})
