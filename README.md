# Volatility Regime Shift and Extreme Tail Risk of Tesla Stock Returns

[![R](https://img.shields.io/badge/R-4.3.2-276DC3?logo=r&logoColor=white)](https://www.r-project.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Reproduction](https://img.shields.io/badge/end--to--end-~55s-brightgreen)]()

A reproducible empirical pipeline that answers one question:

> **When Tesla was added to the S&P 500, did its volatility *mechanism* change — and did the tail risk actually get smaller, or only quieter?**

The short answer from the data: the official announcement was on **2020-11-16**, but the structural break in the data is **2021-03-18** — four months later, once passive funds had finished building the position. After that point the *unconditional* volatility level fell, while the *left tail* became structurally heavier.

This repository is the code and reproduction record behind my BSc thesis
*Quantitative Research on Volatility Characteristics of Tesla Stock Returns*
(Luo Enze, Zhongnan University of Economics and Law, 2026).

---

## Pipeline at a glance

```
prices ─► log returns ─► Bai-Perron break + Monte-Carlo placebo
                              │
                              ├─► stage 1 (retail-dominated)
                              └─► stage 2 (institutional)
                                        │
        sGARCH(1,1)-t  ◄────────────────┘
              │
              ├─► standardised residuals ─► POT-GPD tail fit (per stage)
              │                                   │
              └───────────────────────────────────┴─► dynamic VaR / ES
                                                          │
                                          252-day out-of-sample backtest
                                          Kupiec UC + Christoffersen CC
```

## Quick start

```bash
git clone https://github.com/softbad123/tesla-volatility-evt.git
cd tesla-volatility-evt
Rscript data/fetch_data.R        # refresh prices from Yahoo Finance (optional)
Rscript R/99_run_all.R           # full pipeline, ~55 s
```

Requirements: R ≥ 4.2 and

```r
install.packages(c("xts","zoo","tseries","FinTS","moments",
                   "strucchange","car","rugarch","forecast","evd","jsonlite"))
```

All tables are written to `output/tables/`.

---

## Results

### 1. Where the regime actually changed

Bai-Perron with the number of breaks selected by BIC (null model BIC = −6851.23 vs. one-break BIC = −6853.27) locates a single endogenous break at **2021-03-18**.

| Test | Statistic | p | Reading |
|---|---|---|---|
| Chow at announcement (2020-11-16) | F = 11.09 | 0.0009 | announcement day is already unstable |
| Levene across the break | F = 14.64 | 0.0001 | variance homogeneity rejected |
| Monte-Carlo time placebo (N = 500) | 5/500 exceed | **0.0100** | real break is not a random draw |

Variance centre falls from **0.0025 → 0.0014** across the break: the volatility *floor* drops, consistent with deeper institutional order flow.

![Absolute log returns with the detected break](figures/fig06_abs_return_breaks.png)

### 2. The asymmetry runs the "wrong" way in stage 1

ARMA(0,0)–sGARCH(1,1)–skewed-t, QMLE:

| | μ | ω | α₁ | β₁ | ν |
|---|---|---|---|---|---|
| full sample | 0.00209 | 2.5e-05 | 0.0571 | 0.9326 | 4.40 |

Persistence α₁+β₁ = **0.990** (stage 1: 0.999, stage 2: 0.993) — near-integrated volatility, so shocks decay slowly.

![News impact curves of the two stages](figures/fig11_nic_overlap.png)

### 3. The tail got heavier even as the level got calmer

Peaks-over-threshold, GPD fitted to negative standardised residuals at the 90th percentile:

| Stage | ξ (shape) | s.e. | β (scale) | exceedances |
|---|---|---|---|---|
| stage 1 (retail) | **−0.275** | 0.130 | 0.908 | 41 / 410 |
| stage 2 (institutional) | **+0.083** | 0.105 | 0.595 | 121 / 1203 |

Two-sided Z test on Δξ: **Z = 2.15, p = 0.0317**.

A negative shape parameter means a bounded (Weibull-type) tail; a positive one means a heavy (Fréchet-type) tail. The regime shift moves the residual tail from bounded to heavy — routine volatility was smoothed, but the extreme left tail became unbounded.

![GPD tail comparison](figures/fig14_gpd_tail_compare.png)

### 4. Out-of-sample VaR / ES, 252 days

Rolling one-step-ahead volatility (moving window, re-estimated every 5 days), EVT quantile from in-sample residuals:

| Model | Hits | Expected | Kupiec p | Christoffersen p |
|---|---|---|---|---|
| sGARCH-EVT (rolling) | 8 | 12.6 | 0.155 | 0.280 |
| sGARCH-EVT (static forecast) | 6 | 12.6 | 0.034 | 0.092 |
| naive rolling sd + normal | 8 | 12.6 | 0.155 | 0.280 |

![Out-of-sample VaR and ES](figures/fig15_var_es_backtest.png)

Both coverage tests are passed by the rolling specification, in a *conservative* direction (8 hits vs. 12.6 expected). **The naive benchmark passes as well — on this sample the EVT machinery does not beat a rolling standard deviation in hit count.** See limitations.

---

## Reproduction status vs. the thesis

Honest bookkeeping. The thesis reports numbers from a price file that is not part of this repository (a different vendor / adjustment convention), so this table records what the committed pipeline actually produces today.

| Quantity | Thesis | This repo | Status |
|---|---|---|---|
| skewness | −0.0679 | −0.0680 | ✓ |
| excess kurtosis | 6.5117 | 6.5116 | ✓ |
| break date | 2021-03-18 | 2021-03-18 | ✓ |
| Chow F at 2020-11-16 | 11.23 | 11.09 | ≈ |
| Levene F | 14.78 | 14.64 | ≈ |
| variance centre (stage1→2) | 0.0042 → 0.0015 | 0.0025 → 0.0014 | direction ✓, level differs |
| placebo empirical p | 0.1360 | **0.0100** | ✗ |
| ξ stage 1 | −0.2593 | −0.2753 | ≈ |
| ξ stage 2 | +0.0774 | +0.0832 | ≈ |
| Δξ Z-test p | 0.0331 | 0.0317 | ≈ |
| 252-day hits | 12 | **8** | ✗ |
| Kupiec p | 0.8613 | **0.1553** | ✗ |
| Christoffersen p | 0.5390 | 0.2799 | ✗ |

Two divergences are substantive and are documented in [`docs/REPRO_NOTES.md`](docs/REPRO_NOTES.md):

- **Placebo p-value.** The thesis reports 0.1360, which does *not* reject a random break at conventional levels and is inconsistent with the thesis text. The committed pipeline (same seed, same replication count) returns 0.0100. The reproducible evidence is *stronger* than the published claim, not weaker — which suggests the thesis number is a transcription or implementation error. This is the first item to re-check before citing the placebo result anywhere.
- **Backtest hits.** 8 vs. 12 comes from a protocol difference: the appendix snippet uses the in-sample fitted σ of the full stage-2 fit, which is not an out-of-sample test. This repo uses a rolling forecast and reports the static variant as a sensitivity row.

The exogenous 4-dimensional event matrix (news polarity × volume surge ratio) that powers the sGARCH-**X** part is **not** included, because it was built from a news corpus that is not redistributable. The code path exists (`build_events()` in `R/03_sgarchx.R`, `USE_X` in `R/00_setup.R`) and falls back to plain sGARCH when the file is absent. Consequently the thesis coefficients on extreme-positive (0.0088) and extreme-negative (0.0041) shocks are **not reproduced here**.

---

## Repository layout

```
R/             five-module pipeline + one-command runner
data/          price CSV + refresh script
figures/       the 15 figures from the thesis (renamed, fig01…fig15)
paper/         thesis PDF and LaTeX source
docs/          method notes (中文) and reproduction log
output/        generated tables (not committed)
```

## Known limitations

1. **Single asset.** One series, one break. A cross-asset panel would separate a Tesla story from an index-inclusion story.
2. **Break-date uncertainty is wide.** The 95% confidence interval of the break spans observations 269–750; the point estimate is sharp but the date is not identified with precision.
3. **POT threshold is fixed at the 90th percentile** rather than selected by a stability plot of ξ.
4. **No EVT advantage in hit count** on this window — the value of the EVT layer here is a properly scaled ES and an unbounded tail, not better VaR coverage.
5. **The X part is unverified** (see above).

## Data & citation

Daily OHLCV, 2019-08-01 → 2025-12-31 (1 613 trading days), split- and dividend-adjusted close, retrieved from Yahoo Finance via `data/fetch_data.R`. Market data remains subject to the provider's terms; it is committed here only so that the results are reproducible.

```bibtex
@misc{luo2026teslavol,
  author = {Luo, Enze},
  title  = {Quantitative Research on Volatility Characteristics of Tesla Stock Returns},
  year   = {2026},
  note   = {BSc thesis, Zhongnan University of Economics and Law;
            code: https://github.com/softbad123/tesla-volatility-evt}
}
```

MIT licensed (code). The thesis text remains © the author.

---

## 中文说明

这是本科毕业论文《特斯拉股价收益率波动特征的量化研究》的**可复现代码仓库**。

用一条命令跑完五个模块：数据与基础检验 → Bai-Perron 结构断点 + 蒙特卡洛安慰剂 → sGARCH 建模与新闻冲击曲线 → POT-GPD 极值尾部 → 252 天样本外 VaR/ES 回测。

三个结论：真实结构断点在 **2021-03-18**（比标普 500 公告日晚 4 个月）；断点后无条件波动水平下降，但**左尾形态由有界转为厚尾**（ξ 由 −0.275 升至 +0.083，p = 0.032）；样本外 VaR 通过 Kupiec 与 Christoffersen 双重检验，方向偏保守。

`docs/REPRO_NOTES.md` 逐条记录了与论文原文的差异——包括两处**没能复现**的数字。把差异写清楚，比让结果好看更重要。
