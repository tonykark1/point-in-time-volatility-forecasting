"""Refit the demo HAR and HAR + VIX comparison with statsmodels and compare with R.

Run from the repository root:
    Rscript scripts/crosscheck/export_demo.R
    python scripts/crosscheck/har_statsmodels.py
Needs pandas and statsmodels. Reads the bundled simulated fixture and the R metrics,
and writes results/crosscheck_statsmodels.csv.
"""
import numpy as np
import pandas as pd
import statsmodels.formula.api as smf

r = pd.read_csv("scripts/crosscheck/tmp/r_metrics.csv").set_index("Model")  # from R/demo.R

dt = pd.read_csv("data/demo/input/macro_fixture.csv", parse_dates=["date", "target_available_date_5d"])
dt = dt.sort_values("date").reset_index(drop=True)
split = int(np.floor(len(dt) * 0.65))  # config_demo.yml: macro_initial_fraction
test_start = dt["date"].iloc[split]
train = dt.iloc[:split]
train = train[train["target_available_date_5d"] < test_start]  # target must be known before testing
test = dt.iloc[split:]

formulas = {
    "HAR": "log_forward_rv_5d ~ log_har_daily + log_har_weekly + log_har_monthly",
    "HAR_VIX": "log_forward_rv_5d ~ log_har_daily + log_har_weekly + log_har_monthly + log_vix",
}
rows = []
for name, formula in formulas.items():
    fit = smf.ols(formula, data=train).fit()
    pred = np.exp(fit.predict(test))
    actual = np.exp(test["log_forward_rv_5d"])
    qlike = float(np.mean(np.log(pred) + actual / pred))
    rmse = float(np.sqrt(np.mean((actual - pred) ** 2)))
    rows.append({"model": name, "train_rows": len(train), "test_rows": len(test),
                 "qlike_r": r.loc[name, "QLIKE"], "qlike_statsmodels": qlike,
                 "qlike_diff": qlike - r.loc[name, "QLIKE"],
                 "rmse_r": r.loc[name, "RMSE"], "rmse_statsmodels": rmse,
                 "rmse_diff": rmse - r.loc[name, "RMSE"]})
out = pd.DataFrame(rows)
out.to_csv("results/crosscheck_statsmodels.csv", index=False)
print(out.to_string(index=False, float_format=lambda v: f"{v:.10g}"))
