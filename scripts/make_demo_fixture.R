# Writes data/demo/input/macro_fixture.csv: a simulated daily return series
# with the columns the demo reads. No market data is used. Log variance
# follows a stationary AR(1); returns are Gaussian given the variance; the
# VIX-like column is a noisy annualised volatility of the next five days.
# Run from the repository root: Rscript scripts/make_demo_fixture.R

set.seed(20260813)
rows <- 1400L
burn <- 300L
n <- burn + 22L + rows + 5L

mu <- log(1e-4)  # unconditional daily variance near 1% daily volatility
phi <- 0.98
log_var <- numeric(n)
log_var[[1L]] <- mu
shocks <- rnorm(n, sd = 0.20)
for (t in 2:n) log_var[[t]] <- mu + phi * (log_var[[t - 1L]] - mu) + shocks[[t]]

log_return <- sqrt(exp(log_var)) * rnorm(n)
rv_1d <- log_return^2

trailing_mean <- function(x, width) {
  out <- rep(NA_real_, length(x))
  for (t in seq.int(width, length(x))) out[[t]] <- mean(x[(t - width + 1L):t])
  out
}
forward_sum <- function(x, horizon) {
  out <- rep(NA_real_, length(x))
  for (t in seq_len(length(x) - horizon)) out[[t]] <- sum(x[(t + 1L):(t + horizon)])
  out
}

expected_5d <- vapply(seq_len(n), function(t) {
  mean(exp(log_var[t + seq_len(5L)][t + seq_len(5L) <= n]))
}, numeric(1))
log_vix <- log(100 * sqrt(252 * expected_5d)) + rnorm(n, sd = 0.08)

weekdays_from <- function(start, count) {
  candidates <- seq(as.Date(start), by = "day", length.out = ceiling(count * 1.5) + 10L)
  candidates <- candidates[!format(candidates, "%u") %in% c("6", "7")]
  candidates[seq_len(count)]
}
dates <- weekdays_from("2001-01-01", n)

panel <- data.frame(
  date = dates,
  log_return = log_return,
  rv_1d = rv_1d,
  log_har_daily = log(pmax(rv_1d, 1e-12)),
  log_har_weekly = log(trailing_mean(rv_1d, 5L)),
  log_har_monthly = log(trailing_mean(rv_1d, 22L)),
  log_vix = log_vix,
  log_forward_rv_5d = log(pmax(forward_sum(rv_1d, 5L), 1e-12)),
  target_available_date_5d = c(dates[-seq_len(5L)], rep(as.Date(NA), 5L))
)
keep <- seq.int(burn + 22L + 1L, burn + 22L + rows)
panel <- panel[rev(keep), ]  # newest first, as in the original fixture layout

dir.create("data/demo/input", recursive = TRUE, showWarnings = FALSE)
utils::write.csv(panel, "data/demo/input/macro_fixture.csv", row.names = FALSE, quote = FALSE)
cat(sprintf("Wrote %d simulated rows (%s to %s)\n", nrow(panel),
  min(panel$date), max(panel$date)))
