# ============================================================
#  00_setup.R  --  global setup
#  Reproducible pipeline for the BSc thesis:
#  "Quantitative Research on Volatility Characteristics of
#   Tesla Stock Returns"  (Luo Enze, ZUEL, 2026)
# ============================================================

pkgs <- c("xts", "zoo", "tseries", "FinTS", "moments",
          "strucchange", "car", "rugarch", "forecast", "evd", "jsonlite")
for (p in pkgs) {
  if (!requireNamespace(p, quietly = TRUE)) {
    stop(sprintf("Package '%s' is required. Run: install.packages('%s')", p, p))
  }
}
suppressPackageStartupMessages({
  library(xts); library(zoo); library(tseries); library(FinTS); library(moments)
  library(strucchange); library(car); library(rugarch); library(forecast); library(evd)
})

## ---------------- parameters (identical to the thesis) ----------------
SEED        <- 2026L   # seed of the Monte-Carlo placebo test
N_SIM       <- 500L    # number of placebo replications
H_TRIM      <- 0.15    # minimal segment size, Bai-Perron
MAX_BREAKS  <- 3L      # candidate number of breaks
ALPHA_VAR   <- 0.95    # VaR confidence level
TEST_WIN    <- 252L    # out-of-sample window, trading days
POT_Q       <- 0.90    # POT threshold (90th percentile of losses)
USE_X       <- FALSE   # sGARCH-X: needs data/news_events.csv (see 03_sgarchx.R)

## ---------------- output folders ----------------
dir.create("output/tables",  recursive = TRUE, showWarnings = FALSE)
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)

cat(sprintf("[00] R %s.%s | parameters loaded\n",
            R.version$major, R.version$minor))
