# News

## v0.1.0 (2026-12-15)

First tagged release of the point-in-time variance forecasting study, covering S&P 500 forecasts at 1, 5, 10 and 22 trading days from 2008 to 2026.

- The demo fixture is now a seeded simulation from `scripts/make_demo_fixture.R`. It replaces a fixture that contained real S&P 500 and VIX data.
- Two README claims without a committed script or output were removed: the VIX-lag sensitivity and the smearing-corrected losses.
- Job-search notes were removed from `archive/`.
- The report's reproduction section points to the targets workflow.
- The README has a quick start on the simulated fixture and a validation findings table, and CI reports test coverage.
- The README opens with a model card, and the demo HAR fits are cross-checked against `statsmodels` (`scripts/crosscheck/`).
