# ============================================================
#  01_data.R  --  Module 1: returns and pre-tests
#  Returns are expressed in PERCENT, as in the revised thesis.
# ============================================================

stopifnot(file.exists("data/tsla_daily.csv"))
raw <- read.csv("data/tsla_daily.csv", stringsAsFactors = FALSE)
raw$Date <- as.Date(raw$Date)
raw <- raw[order(raw$Date), ]

px    <- xts(raw$AdjClose, raw$Date)          # split- and dividend-adjusted
lr    <- na.omit(diff(log(px)))
r     <- as.numeric(lr) * 100                 # percent
dates <- index(lr)
n     <- length(r)

## ---------------- normality, stationarity, ARCH ----------------
jb  <- jarque.bera.test(r)
sw  <- shapiro.test(r)
adf <- adf.test(r)
arch1  <- ArchTest(r, lags = 1L)
arch10 <- ArchTest(r, lags = 10L)

## ADF depends on the lag order / deterministic spec, so report a grid
adf_grid <- data.frame(
  spec = c("adf.test (default k)", "adf.test k=0", "adf.test k=10",
           "PP (Z-alpha)", "KPSS (level)"),
  statistic = c(as.numeric(adf$statistic),
                as.numeric(adf.test(r, k = 0)$statistic),
                as.numeric(adf.test(r, k = 10)$statistic),
                as.numeric(pp.test(r)$statistic),
                as.numeric(kpss.test(r)$statistic))
)

## ---------------- moment diagnostics ----------------
kurt_total <- mean((r - mean(r))^4) / stats::var(r)^2      # total kurtosis
kurt_exc   <- kurt_total - 3
n3 <- sum(abs(r - mean(r)) > 3 * sd(r))
n4 <- sum(abs(r - mean(r)) > 4 * sd(r))

cat(sprintf("[01] n = %d | %s -> %s | returns in %%\n", n,
            as.character(dates[1]), as.character(dates[n])))
cat(sprintf("     mean = %.3f%% | sd = %.2f%% | skew = %.4f | kurt(total) = %.4f (excess %.4f)\n",
            mean(r), sd(r), skewness(r), kurt_total, kurt_exc))
cat(sprintf("     JB = %.2f (p = %.4f) | SW = %.4f | ADF = %.2f (p = %.4f)\n",
            jb$statistic, jb$p.value, sw$statistic, adf$statistic, adf$p.value))
cat(sprintf("     ARCH-LM(1) = %.2f (p = %.4f) | ARCH-LM(10) = %.2f (p = %.4f)\n",
            arch1$statistic, arch1$p.value, arch10$statistic, arch10$p.value))
cat(sprintf("     |r| > 3sd: %d days (%.2f%%) | > 4sd: %d days\n",
            n3, 100 * n3 / n, n4))

tab1 <- data.frame(
  statistic = c("n", "mean (%)", "sd (%)", "skewness", "kurtosis (total)",
                "kurtosis (excess)", "Jarque-Bera", "JB p", "Shapiro-Wilk",
                "ADF", "ADF p", "ARCH-LM(1)", "ARCH-LM(1) p",
                "ARCH-LM(10)", "ARCH-LM(10) p", "days |r|>3sd", "days |r|>4sd"),
  value = c(n, mean(r), sd(r), skewness(r), kurt_total, kurt_exc,
            as.numeric(jb$statistic), jb$p.value, as.numeric(sw$statistic),
            as.numeric(adf$statistic), adf$p.value,
            as.numeric(arch1$statistic), arch1$p.value,
            as.numeric(arch10$statistic), arch10$p.value, n3, n4)
)
write.csv(tab1, "output/tables/table1_descriptive.csv", row.names = FALSE)
write.csv(adf_grid, "output/tables/table1b_adf_grid.csv", row.names = FALSE)
cat("     ADF grid:", paste(sprintf("%s=%.2f", adf_grid$spec, adf_grid$statistic),
                            collapse = " | "), "\n")
