# tesla-volatility-evt

特斯拉股价波动结构转型与尾部风险量化 —— 本科毕业论文的可复现工程实现。
样本：TSLA 复权日度数据，2019-08-01 至 2025-12-31，1613 个交易日收益率。
方法：内生结构断点 → 分阶段 sGARCH-t / GJR-t → POT-GPD 尾部 → 双层 VaR/ES 滚动回测。
一条命令复现全部表格：`Rscript R/99_run_all.R`（R ≥ 4.3，约 1 分钟）。

> **核心结论（与论文修订版一致）**：散户主导期向机构沉淀期转型后，特斯拉的
> **波动中枢显著下移**（年化波动 78.9% → 59.7%），**极端损失绝对水平全面下降**，
> 但**厚尾特征并未消除**（两阶段 GPD 形状参数差异不显著，p = 0.55）；
> “利好冲击强于利空”的逆向狂热假说**未获数据支持**。

---

## Key results (this repo's run, R 4.3.2 / rugarch)

| 模块 | 结果 |
|---|---|
| 描述统计 | 偏度 −0.068，峰度 6.50，JB = 830.0 (p≈0)，ARCH-LM(10) = 74.3 (p≈0) |
| 内生断点 | **2021-03-18**（BIC 选阶 m*=1，滞后标普纳入公告约 4 个月） |
| 方差齐性 | Brown-Forsythe F = 15.34 (p = 9.3e-5)；公告日 F = 10.30 (p = 0.0014) |
| 时间安慰剂 | N = 1000，仅 2 次超过真实 F → **p = 0.002**，排除伪断点 |
| 波动中枢 | 阶段一 sd 4.97%/日（年化 78.9%）→ 阶段二 3.76%/日（年化 59.7%） |
| GARCH 持续性 | α+β：0.9990 → 0.9931；冲击响应 α：0.261 → 0.040；t 自由度 ν：3.3 → 5.3 |
| 方向不对称 | GJR γ 两阶段均不显著（t = 0.24 / 1.37）；半方差比 0.736 / 0.970，CI 均跨 1 |
| 大涨大跌 | ≥5% 涨/跌：57/33 (p=0.015，涨多) → 90/96 (p=0.714，对称) |
| GPD 形状 ξ | +0.132 → −0.002，差异 z = −0.60，**p = 0.550 不显著** |
| 静态 VaR95/ES95 | 6.92%/11.52% → 6.05%/8.51%（99%、99.5% 档同步收窄） |
| 703 天滚动回测 | 双层 EVT：95% 击穿 31 次 (Kupiec p=0.46)、99% 击穿 7 次 (**p=0.99**)，ES 校准比 1.00 |
| 对照模型 | 正态 VaR 两头失守：95% 过保守 (23 次, p=0.025)、99% 失守 (13 次, p=0.043) |

完整数值见 `output/tables/`（运行后生成，7 张主表 + 2 张附表 + 回测逐日序列）。
与论文数字的微小差异及原因，逐条记录在 [`docs/REPRO_NOTES.md`](docs/REPRO_NOTES.md)。

## Quickstart

```bash
git clone https://github.com/softbad123/tesla-volatility-evt.git
cd tesla-volatility-evt
Rscript -e "install.packages(c('xts','zoo','tseries','FinTS','moments','strucchange','car','rugarch','forecast','evd'))"
Rscript R/99_run_all.R        # ~1 min, all tables -> output/tables/
```

数据已随仓库提交（`data/tsla_daily.csv`），无需联网即可复现；
如需刷新数据：`Rscript data/fetch_data.R`（Yahoo Finance chart API）。

## Repository layout

```
R/
  00_setup.R        # packages + global parameters (seed, N_SIM, W, step ...)
  01_data.R         # returns (%), normality / ADF / ARCH-LM, ADF spec grid
  02_breaks.R       # Bai-Perron + BIC, Brown-Forsythe, Monte-Carlo placebo
  03_garch.R        # sGARCH-t & GJR-t per stage, persistence, half-life
  04_asymmetry.R    # semivariance ratio + bootstrap CI, large moves, Engle-Ng
  05_evt.R          # POT-GPD on raw losses, xi difference test, VaR/ES grid
  06_backtest.R     # W=500 rolling, refit every 21d, 3 models x 2 levels,
                    # Kupiec & Christoffersen implemented from scratch
  99_run_all.R      # one-command entry point
data/               # tsla_daily.csv + fetch script + data dictionary
figures/            # 14 figures from the thesis (see gallery below)
paper/              # thesis PDF + LaTeX source (revised version)
docs/
  METHOD_NOTES.md   # 中文方法论导读：每个模块在做什么、为什么、面试十问
  REPRO_NOTES.md    # 复现环境、与论文数字的逐项对照、已知坑
output/tables/      # generated CSVs (gitignored, recreated by the pipeline)
```

## Gallery

| | |
|---|---|
| ![returns](figures/fig04_log_return_timeline.png) 收益率时序 | ![breaks](figures/fig06_abs_return_breaks.png) 波动代理与断点 |
| ![bic](figures/fig07_baiperron_bic_rss.png) BIC/RSS 选阶 | ![placebo](figures/fig08_placebo_distribution.png) 安慰剂分布 |
| ![qq1](figures/fig01_stage1_qq.png) 阶段一 Q-Q | ![qq2](figures/fig02_stage2_qq.png) 阶段二 Q-Q |
| ![asym](figures/fig09_asymmetry.png) 方向性不对称检验 | ![vol](figures/fig10_cond_volatility.png) 条件波动率对比 |
| ![kde](figures/fig11_kde_overlap.png) 两阶段密度重叠 | ![gpd](figures/fig12_gpd_tail.png) GPD 尾部对比 |
| ![thr](figures/fig13_gpd_threshold.png) 阈值敏感性 | ![bt](figures/fig14_backtest.png) 样本外 VaR/ES 盲测 |

## Honest notes

- 本项目为**毕业论文的 AI 辅助协作开发 + 独立复现审计**：分析框架与论文写作借助
  AI 工具完成，本仓库的 R 管线为独立重写（论文附录为 Python），并对全部关键数字
  做了逐项复核。复现中发现并修正的问题记录在 `docs/REPRO_NOTES.md`。
- 论文经历过一次重要修订：早期版本的“机构化加剧尾部风险”结论在复核中被推翻，
  当前仓库与论文**修订版**口径一致——尾部绝对水平下降、厚尾未消除。
- 数据为 Yahoo Finance 复权价，与论文所用东方财富/纳斯达克数据存在微小差异，
  不影响任何结论方向；差异明细见复现说明。
- 本项目仅用于学术与求职作品展示，**不构成投资建议**。

## License

MIT（代码）。`paper/` 下论文版权归作者本人所有；行情数据遵循数据提供方条款。
