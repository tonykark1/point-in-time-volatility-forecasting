# Writes the full-precision demo metrics from R/demo.R for the statsmodels cross-check.
# Run from the repository root: Rscript scripts/crosscheck/export_demo.R
for (f in list.files("R", pattern = "[.]R$", full.names = TRUE)) source(f)
config <- yaml::read_yaml("config_demo.yml")$demo
result <- run_demo_macro(read_demo_input(config), config)
dir.create("scripts/crosscheck/tmp", showWarnings = FALSE)
data.table::fwrite(result$metrics, "scripts/crosscheck/tmp/r_metrics.csv")
