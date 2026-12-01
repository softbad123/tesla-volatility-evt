# ============================================================
#  data/fetch_data.R  --  refresh data/tsla_daily.csv from Yahoo Finance
#  The committed CSV was produced with this script on 2026-12-01.
#  Run:  Rscript data/fetch_data.R
# ============================================================

suppressPackageStartupMessages(library(jsonlite))

symbol <- "TSLA"
from   <- as.integer(as.POSIXct("2019-08-01 00:00:00", tz = "UTC"))
to     <- as.integer(as.POSIXct("2026-01-01 00:00:00", tz = "UTC"))

url <- sprintf(
  "https://query1.finance.yahoo.com/v8/finance/chart/%s?period1=%d&period2=%d&interval=1d&events=div%%2Csplit",
  symbol, from, to)

js  <- jsonlite::fromJSON(url)
res <- js$chart$result
ts  <- as.POSIXct(res$timestamp, origin = "1970-01-01", tz = "UTC")
q   <- res$indicators$quote[[1]]
adj <- res$indicators$adjclose[[1]]$adjclose

out <- data.frame(
  Date      = as.Date(ts),
  Open      = q$open,
  High      = q$high,
  Low       = q$low,
  Close     = q$close,
  AdjClose  = adj,
  Volume    = q$volume
)
out <- out[stats::complete.cases(out), ]

write.csv(out, "data/tsla_daily.csv", row.names = FALSE)
cat(sprintf("wrote %d rows: %s -> %s\n", nrow(out),
            min(out$Date), max(out$Date)))
