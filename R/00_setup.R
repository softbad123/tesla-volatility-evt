# ============================================================
#  00_setup.R  --  global setup (revised specification)
#  Reproducible pipeline for the revised analysis of the thesis
#  "Quantitative Research on Volatility Characteristics of
#   Tesla Stock Returns"  (Luo Enze, ZUEL, 2026)
# ============================================================

pkgs <- c("xts", "zoo", "tseries", "FinTS", "moments", "strucchange",
          "car", "rugarch", "forecast", "evd")
for (p in pkgs) {
  if (!requireNamespace(p, quietly = TRUE))
    stop(sprintf("Package '%s' is required. Run: install.packages('%s')", p, p))
}
suppressPackageStartupMessages({
  library(xts); library(zoo); library(tseries); library(FinTS); library(moments)
  library(strucchange); library(car); library(rugarch); library(forecast); library(evd)
})

## ---------------- parameters (identical to the revised thesis) ----------------
SEED        <- 2026L      # placebo-test seed
N_SIM       <- 1000L      # Monte-Carlo replications
H_TRIM      <- 0.15       # minimal segment size, Bai-Perron
MAX_BREAKS  <- 5L         # candidate number of breaks
ANNOUNCE    <- as.Date("2020-11-16")
POT_Q       <- 0.90       # POT threshold quantile
ALPHAS      <- c(0.95, 0.99, 0.995)
VIRTUAL_W   <- 500L       # rolling window, trading days
REFIT_EVERY <- 21L        # re-estimation frequency
N_BOOT      <- 1000L      # bootstrap replications for the semivariance ratio

dir.create("output/tables",  recursive = TRUE, showWarnings = FALSE)
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)

cat(sprintf("[00] R %s.%s | revised specification loaded\n",
            R.version$major, R.version$minor))
