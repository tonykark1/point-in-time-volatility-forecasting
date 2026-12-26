# Equity volatility forecasts with release-dated data

[![CI](https://github.com/tonykark1/point-in-time-volatility-forecasting/actions/workflows/ci.yml/badge.svg)](https://github.com/tonykark1/point-in-time-volatility-forecasting/actions/workflows/ci.yml) [![coverage](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/tonykark1/point-in-time-volatility-forecasting/badges/coverage.json)](https://github.com/tonykark1/point-in-time-volatility-forecasting/actions/workflows/ci.yml)

This R project compares S&P 500 variance forecasts over 1, 5, 10 and 22 trading days.

## Model card

| | |
|---|---|
| Purpose | Compare seven S&P 500 variance forecasting models (HAR, HAR + VIX, HAR + rates, ridge, elastic net, random forest, XGBoost) at 1, 5, 10 and 22 trading days, using only data available at each forecast date. |
| Intended use | Research evidence on whether release-dated macro data and machine learning beat HAR, and a template for leakage-safe forecast evaluation. |
| Not for | Trading, VaR or margin models. No positions, costs or strategy returns are modelled. |
| Data | S&P 500 daily closes, market VIX and release-dated US macro series, with forecast dates 3 July 2008 to 7 August 2026. The source lake is private. Result snapshots and a simulated demo fixture are committed. |
| Key assumptions | Close-to-close squared returns proxy future variance, an after-close convention applies to same-day VIX and HAR inputs, and models are fitted in log variance. |
| Known weaknesses | No smearing correction. QLIKE is sensitive to single under-forecasts. One index only. The 22-day VIX gain does not survive Holm adjustment (findings F3, F4). |
| Headline metrics | Elastic net has the lowest QLIKE at 1 and 5 days, HAR + VIX at 10 and 22 days. Both beat HAR at 1-10 days after Holm adjustment over 24 comparisons. See [Results](#results). |
| Cross-check | The demo HAR and HAR + VIX losses match `statsmodels` to 1.8e-15. See [Independent cross-check](#independent-cross-check). |

## Run the demo

After installing the [demo dependencies](#deterministic-demo), run `Rscript scripts/run_demo.R` from the repository root. The demo checks the workflow. [Full reproduction](#full-reproduction) requires the historical input archive.

The core comparison also runs in a few lines on the bundled simulated fixture. From the repository root, with the [demo dependencies](#deterministic-demo) installed:

```r
for (f in list.files("R", pattern = "[.]R$", full.names = TRUE)) source(f)

config <- yaml::read_yaml("config_demo.yml")$demo
fixture <- read_demo_input(config)   # 1,400 simulated rows, seeded
result <- run_demo_macro(fixture, config)

cat("Train rows:", result$train_rows, " test rows:", result$test_rows,
    " test starts:", format(result$test_start), "\n")
print(result$metrics, digits = 4)
```

```text
Train rows: 905  test rows: 490  test starts: 2005-09-21
     Model Forecasts  QLIKE      RMSE
    <char>     <int>  <num>     <num>
1:     HAR       490 -7.127 0.0003141
2: HAR_VIX       490 -7.231 0.0002800
```

These are losses on simulated data. They check the split, the target-availability gate and the model code, and say nothing about the S&P 500 results.

![Headline chart](Headline.png)

[Vector chart](Headline.pdf) · [Original evidence](https://github.com/tonykark1/point-in-time-volatility-forecasting/blob/625253059ffb7c950baf925c5b0f3f52e996afe1/results/feature_ablation.csv) · [Method](https://github.com/tonykark1/point-in-time-volatility-forecasting/blob/625253059ffb7c950baf925c5b0f3f52e996afe1/scripts/run_ablation.R)

Claude and Codex assisted throughout this study. Full author verification is pending.

![Forecast loss relative to HAR](figures/benchmark-relative-qlike.png)

## Results

| Horizon | Lowest-QLIKE model | Forecast records | QLIKE | Variance RMSE |
|---:|:---|---:|---:|---:|
| 1 day | Elastic Net | 4,552 | -6.604444 | 0.000569 |
| 5 days | Elastic Net | 4,548 | -6.681293 | 0.001783 |
| 10 days | HAR + VIX | 4,543 | -5.916593 | 0.003007 |
| 22 days | HAR + VIX | 4,531 | -4.946431 | 0.006556 |

At 10 days, HAR plus VIX and Elastic Net are nearly tied on average QLIKE. No direct pairwise significance claim is made between them. The [original feature comparison](results/feature_ablation.csv) uses the horizon-based lag rule.

Against plain HAR, both HAR + VIX and Elastic Net have lower QLIKE at 1, 5 and 10 days under the original horizon-based HAC Diebold–Mariano tests, after Holm adjustment across 24 model-horizon comparisons. At 22 days the adjusted tests find no improvement over HAR. See [the plain-HAR comparisons](results/dm_tests.csv).

A separate [feature comparison](Paired.csv) holds the estimator fixed and varies the predictors. At one day, the full Elastic Net improves on Elastic Net restricted to HAR and VIX inputs. Its Holm-adjusted p-value across eight comparisons rises from 0.00014 under the original lag rule to 0.181 with 22 lags and 0.702 with 66 lags. This result is sensitive to bandwidth. [Year-by-year losses](Years.csv) show how the comparison varies over time.

Run `Rscript -e "testthat::test_file('tests/testthat/test-saved-results.R', stop_on_failure=TRUE)"` to check the published tables, including the Holm corrections from the stored test statistics. Re-estimating the historical forecasts requires the private input archive.

The experiment generated 127,218 model forecasts:

```text
7 models × (4,552 + 4,548 + 4,543 + 4,531 forecast dates)
= 7 × 18,174 date–horizon evaluations
= 127,218 model–date–horizon predictions
```

This is not 127,218 independent market events: models share forecast origins, horizons reuse dates, and multi-day targets overlap. The largest panel contains 4,552 unique forecast dates.

Read the [focused research report](report/analysis.md), inspect the [saved model metrics](results/model_metrics.csv), or browse the [ten diagnostic figures](figures/macro_gallery/).

## Validation findings

Scope: a research comparison of variance forecasts for one index. It is not a production forecasting model. See [Limitations](#limitations).

| ID | Area | Finding | Severity | Status | Evidence |
|---|---|---|---|---|---|
| F1 | Data licensing | The demo fixture was described as synthetic but contained real S&P 500 and VIX data. | High | Fixed. Replaced by a seeded simulation. | [`scripts/make_demo_fixture.R`](scripts/make_demo_fixture.R) |
| F2 | Reporting | Two README claims (a VIX-lag sensitivity and smearing-corrected losses) had no committed script or output. | Medium | Fixed. The claims were removed. | `NEWS.md` |
| F3 | Model | Models are fitted in log variance with no smearing correction, and mean QLIKE is sensitive to single extreme under-forecasts. | Medium | Open, accepted. Only the leading model per horizon is treated as robust. | [Limitations](#limitations) |
| F4 | Inference | The 22-day HAR + VIX gain over HAR is significant only before multiple-testing adjustment (nominal p = 0.0497, Holm p = 0.31). | Medium | Open, accepted. No 22-day claim is made. | [`results/dm_tests.csv`](results/dm_tests.csv) |
| F5 | Timing | The look-ahead controls cover splits, target gating, tuning purges and as-of joins. Market VIX is retrieval-time data with an after-close convention. | Low | Mitigated. Tested, and the convention is stated. | `tests/testthat/test-audit-regressions.R`, `tests/testthat/test-dates.R` |
| F6 | Reproducibility | The snapshot replay scripts reference `renv.snapshot.lock`, which is not in the repository. | Low | Open, accepted. The documented route is the targets workflow. | [`scripts/setup_snapshot.R`](scripts/setup_snapshot.R) |
| F7 | Implementation | The demo's HAR and HAR + VIX fits, split and target gate were reproduced independently with `statsmodels` OLS on the bundled fixture. | Info | Verified. QLIKE and RMSE agree to within 1.8e-15. | `results/crosscheck_statsmodels.csv` |

## Independent cross-check

The demo comparison was rebuilt in Python with `statsmodels`, from the same fixture, split rule and target-availability gate:

```sh
Rscript --vanilla scripts/crosscheck/export_demo.R
python scripts/crosscheck/har_statsmodels.py      # needs pandas and statsmodels
```

| Model | QLIKE, R | QLIKE, `statsmodels` | Difference | RMSE difference |
|---|---:|---:|---:|---:|
| HAR | -7.126772922 | -7.126772922 | -1.8e-15 | 2.7e-17 |
| HAR + VIX | -7.230790301 | -7.230790301 | 0 | 4.1e-17 |

Both use 905 training and 490 test rows. The check covers the HAR estimation, the chronological split and the target gate on simulated data. The S&P 500 results need the private source lake and are not rerun here.

## Data and target

The target is future variance over 1, 5, 10, or 22 trading days, constructed from subsequent S&P 500 close-to-close daily returns. This is a daily variance proxy, not intraday realized volatility.

Inputs include:

- HAR daily, weekly, and monthly volatility components
- market VIX
- release-dated federal funds, Treasury-yield, credit-spread, unemployment, CPI, industrial-production, and real-GDP series.

Market history is retrieval-time data. The macro-release panel retains observation and recorded availability dates, and as-of joins exclude records dated after each forecast origin. Same-day HAR and market-VIX inputs use an after-close convention: a forecast made on day t uses VIX and realized variance through the close of day t. The full source lake is private and is not committed. Compact result snapshots and a small demo fixture are public.

## Models

Seven specifications are evaluated at each horizon:

1. HAR
2. HAR + VIX
3. HAR + rates
4. Ridge
5. Elastic Net
6. Random Forest
7. XGBoost

Ridge, Elastic Net, Random Forest, and XGBoost use small predefined searches on a chronological validation tail. Selection uses log-variance mean squared error. Final ranking uses QLIKE. Linear and regularised models retrain every 22 trading days, while the tree models retrain every 66 days. The negative complexity result therefore applies to these implemented protocols - it is not a universal claim about machine learning.

Method revisions (September 2026). An audit corrected the mapping between `glmnet` validation-loss columns and candidate penalties. A second fix purges training labels that are not yet available at the validation origin, and nests imputation and scaling inside the tuning split. Every committed result was then regenerated from the raw source lake. Headline rankings are unchanged. See [`report/method-fixes.md`](report/method-fixes.md).

## Evaluation protocol

- Forecasting begins after a 756-row history. Target-availability gating leaves slightly fewer eligible training observations at longer horizons.
- Release-dated macro features enter only when recorded as available. Same-day HAR and market-VIX inputs follow the after-close convention.
- A forward target enters training only after its complete horizon has elapsed.
- Test observations never enter imputation, scaling, tuning, or fitting.
- Overlapping-horizon Diebold–Mariano comparisons use Newey-West/HAC inference.
- Fitting errors are retained as missing row-level predictions. This execution's failure count is published in the headline metadata. Underperforming specifications remain visible in the metrics.

Hyperparameter tuning uses only labels available before the first validation origin, with imputation and scaling fitted on that purged inner training subset. Selected models are then refitted on the full eligible outer training window.

## Deterministic demo

The demo needs no private source lake and runs in a few seconds (the configured budget is five minutes). It checks chronological splitting, target-availability gating, and a HAR versus HAR + VIX comparison on a 1,400-row simulated fixture generated by [`scripts/make_demo_fixture.R`](scripts/make_demo_fixture.R) with a fixed seed:

```text
Rscript scripts/run_demo.R
```

Output: `demo/output/macro_demo.html` and `demo/output/runtime.json`.

The demo verifies workflow mechanics on simulated data. It does not reproduce the full 127,218-forecast experiment, and its losses say nothing about the S&P 500 results.

## Full reproduction

The current workflow uses the raw source lake. The [older snapshot manifest](results/run_manifest.json) records a different source tree, including a snapshot lockfile absent from this checkout. Its hashes remain unchanged as historical evidence. Use the raw-source verifier below for a fresh run.

The [pre-refactor revision](https://github.com/tonykark1/point-in-time-volatility-forecasting/tree/3cb0df042c8b2baf925d92e2e115862818d7ee95) is available for comparison. The shared training rule excludes dates and target releases on or after the origin in both model fitting and tuning. Synthetic comparisons covered 480 forecast rows. Historical forecasts were not regenerated for this refactor.

```r
renv::restore()
Sys.setenv(FINANCIAL_RESEARCH_UPSTREAM_ROOT = "path/to/source-lake")
targets::tar_make()
source("scripts/verify_raw_release.R")   # rechecks chronology, metrics and rankings
testthat::test_dir("tests/testthat")
```

The full run reads Parquet/DuckDB inputs from the local source lake without modifying them and writes compact results, figures, and the report. Without that lake, a fresh clone can reproduce the demo and tests, but not the headline numerical experiment.

## Limitations

- Close-to-close squared returns are a noisy volatility proxy. They are not an intraday realized measure.
- The evidence covers one index and forecast dates from 3 July 2008 through 7 August 2026. Other indices and periods are untested.
- HAR + VIX uses retrieval-time market VIX. Availability-date controls apply to the macro-release panel.
- Hyperparameter searches are deliberately narrow and optimise log-MSE rather than QLIKE.
- Models are fitted to log variance and exponentiated for level metrics without a separate smearing correction. Mean QLIKE is sensitive to this choice and to single extreme under-forecasts, so the full rankings below the leading model at each horizon should not be treated as robust. A smearing-corrected comparison is not part of this release.
- Tree models use a less frequent retraining schedule than the other models.
- Nominal DM p-values are not adjusted for the full family of 24 comparisons. The 22-day HAR + VIX comparison is borderline at nominal `p = 0.0497` and is not significant after Holm adjustment (`p = 0.31`).
- No trading positions, turnover, transaction costs, or strategy returns are modelled. These results do not establish trading profitability.

## Repository map

```text
R/macro_vol/          data preparation, walk-forward models, evaluation, figures
data/demo/input/      simulated demo fixture
figures/macro_gallery/ committed diagnostic figures
report/analysis.md    focused research report
results/              auditable result snapshots
scripts/run_demo.R    portable demo entry point
tests/testthat/       timing, leakage, calculation, and result-contract tests
archive/              preserved material from the earlier multi-project version
```

The previous bank-risk and SEC-fundamentals case studies were preserved under [`archive/`](archive/) and are outside this release's active pipeline.

## Licence and data

Code is released under the [MIT licence](LICENSE). Market and macro source data (S&P 500 closes, VIX and the release-dated macro series) are not redistributed. The demo fixture is simulated, and `results/` and `figures/` hold only derived output.
