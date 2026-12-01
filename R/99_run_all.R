# ============================================================
#  99_run_all.R  --  one-command reproduction
#  Usage:  Rscript R/99_run_all.R      (or: make all)
# ============================================================

## make the working directory the repository root
args <- commandArgs(trailingOnly = FALSE)
fa   <- sub("^--file=", "", args[grep("^--file=", args)])
if (length(fa) == 1 && nzchar(fa)) {
  setwd(normalizePath(file.path(dirname(fa), "..")))
}

modules <- c("00_setup.R", "01_data.R", "02_breaks.R",
             "03_sgarchx.R", "04_evt.R", "05_backtest.R")

t0 <- Sys.time()
for (m in modules) {
  cat("\n================", m, "================\n")
  source(file.path("R", m), echo = FALSE)
}

cat(sprintf("\n[99] done in %.1f s -- results in output/tables/\n",
            as.numeric(difftime(Sys.time(), t0, units = "secs"))))
