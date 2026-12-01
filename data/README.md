# data

## `tsla_daily.csv`

Daily OHLCV for Tesla (TSLA), **2019-08-01 → 2025-12-31**, 1 613 trading days.

| column | meaning |
|---|---|
| `Date` | trading date (`YYYY-MM-DD`) |
| `Open` `High` `Low` `Close` | nominal prices |
| `AdjClose` | split- and dividend-adjusted close — **the pipeline uses this column** |
| `Volume` | share volume |

Source: Yahoo Finance chart API, retrieved 2026-12-01 with `fetch_data.R`.
Market data remains subject to the provider's terms of use; it is committed here
only so that the published results can be reproduced without network access.

## Refreshing

```bash
Rscript data/fetch_data.R
```

This rewrites `tsla_daily.csv`. Note that a refresh will extend the series and
therefore shift the out-of-sample window — recompute before comparing numbers.

## `news_events.csv` (optional, not included)

Needed only for the sGARCH-**X** specification (`USE_X <- TRUE` in `R/00_setup.R`).
Schema:

| column | meaning |
|---|---|
| `Date` | trading date |
| `polarity` | `1` positive, `-1` negative, `0` neutral |
| `is_extreme` | `1` extreme event, `0` routine event |
| `vsr` | volume surge ratio, volume / rolling median volume |

The news corpus behind it is not redistributable, so the file is absent and the
pipeline falls back to plain sGARCH. See `docs/REPRO_NOTES.md` §4.
