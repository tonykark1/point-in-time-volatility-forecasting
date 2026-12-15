# Line coverage of R/ by the testthat suite. Writes the rounded percentage to coverage-pct.txt.
library(testthat)
src <- list.files("R", "[.][Rr]$", recursive = TRUE, full.names = TRUE)
tests <- list.files("tests/testthat", "^test.*[.][Rr]$", full.names = TRUE)
cov <- covr::file_coverage(src, tests)
pct <- covr::percent_coverage(cov)
cat(sprintf("Coverage: %.1f%%\n", pct))
writeLines(as.character(round(pct)), "coverage-pct.txt")
