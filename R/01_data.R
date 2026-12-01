# ============================================================
#  01_data.R  --  Module 1: data, log returns, pre-tests
# ============================================================

stopifnot(file.exists("data/tsla_daily.csv"))
raw <- read.csv("data/tsla_daily.csv", stringsAsFactors = FALSE)
raw$Date <- as.Date(raw$Date)
raw <- raw[order(raw$Date), ]

px  <- xts(raw$AdjClose, raw$Date)      # split- and dividend-adjusted close
ret <- na.omit(diff(log(px)))           # daily log returns, decimal scale
names(ret) <- "TSLA"

r <- as.numeric(ret)

## ---------------- descriptive statistics ----------------
desc <- c(
  n         = length(r),
  mean      = mean(r),
  sd        = sd(r),
  skewness  = skewness(r),
  ex_kurt   = kurtosis(r),              # moments::kurtosis = EXCESS kurtosis
  min       = min(r),
  max       = max(r),
  var_full  = var(r)
)
jb  <- jarque.bera.test(r)
sw  <- shapiro.test(r)
adf <- adf.test(r)

## ---------------- ARCH effect, multi-lag scan ----------------
lags <- c(1, 5, 10, 20)
arch_p <- sapply(lags, function(L) unname(ArchTest(r, lags = L)$p.value))

cat(sprintf("[01] n = %d | %s -> %s\n", length(r),
            format(start(ret)), format(end(ret))))
cat(sprintf("     skew = %.4f | ex-kurt = %.4f | JB p = %.4f\n",
            desc["skewness"], desc["ex_kurt"], jb$p.value))
cat(sprintf("     ADF p = %.4f | ARCH-LM p (lag 1/5/10/20) = %s\n",
            adf$p.value, paste(sprintf("%.4g", arch_p), collapse = " / ")))

tab1 <- data.frame(
  statistic = c(names(desc), "JB p-value", "Shapiro p-value", "ADF p-value",
                paste0("ARCH-LM p (lag ", lags, ")")),
  value = c(unname(desc), jb$p.value, sw$p.value, adf$p.value, arch_p)
)
write.csv(tab1, "output/tables/table1_descriptive.csv", row.names = FALSE)
