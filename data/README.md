# data

## `tsla_daily.csv`

Daily OHLCV for Tesla (TSLA), **2019-08-01 → 2025-12-31**: 1 614 price rows,
yielding **1 613 daily log returns** (the first price row has no return).

| column | meaning |
|---|---|
| `Date` | trading date (`YYYY-MM-DD`) |
| `Open` `High` `Low` `Close` | nominal prices |
| `AdjClose` | split- and dividend-adjusted close — **the pipeline uses this column** |
| `Volume` | share volume |

Source: Yahoo Finance chart API, retrieved 2026-12-01 with `fetch_data.R`.
The thesis itself used Eastmoney data cross-checked against Nasdaq; the tiny
price differences do not change any conclusion (see `docs/REPRO_NOTES.md` §2).
Market data remains subject to the provider's terms of use; it is committed here
only so that the published results can be reproduced without network access.

## Refreshing

```bash
Rscript data/fetch_data.R
```

This rewrites `tsla_daily.csv`. Note that a refresh will extend the series and
therefore shift the out-of-sample window — recompute before comparing numbers.
