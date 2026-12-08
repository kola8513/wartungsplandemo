# Run all unit tests:  Rscript tests/testthat.R   (from the project root)
# or from an R session: source("tests/testthat.R")
library(testthat)

test_dir(
  if (dir.exists("tests/testthat")) "tests/testthat" else "testthat",
  stop_on_failure = TRUE
)
