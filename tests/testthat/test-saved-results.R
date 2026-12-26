test_that("committed metrics support the headline result", {
  path <- testthat::test_path("..", "..", "results", "model_metrics.csv")
  skip_if_not(file.exists(path), "committed result snapshot not present")
  metrics <- data.table::fread(path)
  expect_equal(nrow(metrics), 28L)
  expect_equal(data.table::uniqueN(metrics$model), 7L)
  expect_equal(sort(unique(metrics$horizon)), c(1L, 5L, 10L, 22L))
  expect_equal(sum(metrics$forecasts), 127218L)
  best <- metrics[, .SD[which.min(QLIKE)], by = horizon]
  headline_path <- testthat::test_path("..", "..", "results",
    "headline_metrics.json")
  headline <- jsonlite::read_json(headline_path, simplifyVector = TRUE)
  expect_true(headline$result_status %in% c("current", "historical_rebuild_required"))
  if (headline$result_status == "current") {
    expect_identical(headline$method_revision, macro_method_revision())
  } else {
    expect_identical(headline$current_code_method_revision, macro_method_revision())
  }
  saved_best <- data.table::as.data.table(headline$best_qlike_by_horizon)
  expect_equal(best$model, saved_best$model[match(best$horizon, saved_best$horizon_days)])
  expect_equal(headline$failed_forecast_rows, 0L)
})

test_that("the saved feature comparison retains its HAC bandwidth sensitivity", {
  paired <- read.csv(testthat::test_path("..", "..", "Paired.csv"))
  expect_equal(nrow(paired), 8L)
  expect_equal(paired$d, paired$full_QLIKE - paired$HAR_VIX_only_QLIKE,
               tolerance = 1e-12)
  for (stat in c("t", "t22", "t66")) {
    adjusted <- p.adjust(2 * pt(-abs(paired[[stat]]), df = paired$n - 1L), method = "holm")
    expect_equal(adjusted, paired[[paste0(stat, "_adj")]], tolerance = 1e-12)
  }
  one_day <- subset(paired, model == "Elastic_Net" & horizon == 1)
  expect_equal(nrow(one_day), 1L)
  expect_true(one_day$d < 0 && one_day$t_adj < 0.05 &&
              one_day$t22_adj > 0.05 && one_day$t66_adj > 0.05)
})
