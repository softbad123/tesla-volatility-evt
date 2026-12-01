# ============================================================
#  99_run_all.R  --  one-command reproduction
#  Usage:  Rscript R/99_run_all.R
# ============================================================

args <- commandArgs(trailingOnly = FALSE)
fa   <- sub("^--file=", "", args[grep("^--file=", args)])
if (length(fa) == 1 && nzchar(fa)) {
  setwd(normalizePath(file.path(dirname(fa), "..")))
}

modules <- c("00_setup.R", "01_data.R", "02_breaks.R",
             "03_garch.R", "04_asymmetry.R", "05_evt.R", "06_backtest.R")

t_start <- Sys.time()
for (m in modules) {
  cat("\n=================", m, "=================\n")
  source(file.path("R", m), echo = FALSE)
}
cat(sprintf("\n[99] done in %.1f s -- tables in output/tables/\n",
            as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
