# ============================================================
#  02_breaks.R  --  Module 2: endogenous break, Brown-Forsythe,
#                   Monte-Carlo time placebo
# ============================================================

abs_r  <- abs(r)
ts_abs <- ts(abs_r)

## ---------------- 1. global least-squares break, BIC selects m ----------------
bic_null <- BIC(lm(abs_r ~ 1))
bic_m <- sapply(seq_len(MAX_BREAKS), function(m)
  BIC(breakpoints(ts_abs ~ 1, breaks = m, h = H_TRIM)))
bic_path <- c(bic_null, bic_m)
m_best   <- which.min(bic_path) - 1L

bp_obj  <- breakpoints(ts_abs ~ 1, breaks = max(m_best, 1L), h = H_TRIM)
i1      <- bp_obj$breakpoints[1]
bp_date <- dates[i1]

## ---------------- 2. Brown-Forsythe (median-centred Levene) ----------------
bf <- function(a, b) {
  za <- abs(a - median(a)); zb <- abs(b - median(b))
  z  <- c(za, zb); gm <- mean(z)
  ssb <- length(za) * (mean(za) - gm)^2 + length(zb) * (mean(zb) - gm)^2
  ssw <- sum((za - mean(za))^2) + sum((zb - mean(zb))^2)
  c(F = ssb / (ssw / (length(z) - 2)))
}

F_break <- bf(r[1:i1], r[(i1 + 1):n])[["F"]]
p_break <- pf(F_break, 1, n - 2, lower.tail = FALSE)

iA      <- which(dates >= ANNOUNCE)[1]
F_ann   <- bf(r[1:(iA - 1)], r[iA:n])[["F"]]
p_ann   <- pf(F_ann, 1, n - 2, lower.tail = FALSE)

## ---------------- 3. Monte-Carlo time placebo, N = 1000 ----------------
set.seed(SEED)
ks  <- sample(floor(0.20 * n):floor(0.80 * n), N_SIM, replace = TRUE)
sim <- vapply(ks, function(k) bf(r[1:k], r[(k + 1):n])[["F"]], numeric(1))
emp_p <- mean(sim >= F_break)

## ---------------- 4. stage subsamples and stage statistics ----------------
r1 <- r[1:i1]; r2 <- r[(i1 + 1):n]

stage_stats <- function(x) c(
  n = length(x), mean = mean(x), sd = sd(x), ann_sd = sd(x) * sqrt(252),
  skew = skewness(x), kurt = mean((x - mean(x))^4) / stats::var(x)^2,
  q05 = as.numeric(quantile(x, 0.05))
)

cat(sprintf("[02] BIC path (m=0..%d): %s\n", MAX_BREAKS,
            paste(sprintf("%.1f", bic_path), collapse = " / ")))
cat(sprintf("     break at %s (obs %d, h=%.2f) | m* = %d\n", bp_date, i1, H_TRIM, m_best))
cat(sprintf("     Brown-Forsythe at break:      F = %.2f (p = %.3g)\n", F_break, p_break))
cat(sprintf("     Brown-Forsythe at announcement %s: F = %.2f (p = %.4f)\n", ANNOUNCE, F_ann, p_ann))
cat(sprintf("     placebo (%d sims): %d exceed -> p = %.4f\n",
            N_SIM, sum(sim >= F_break), emp_p))
cat(sprintf("     stage1 n=%d sd=%.2f%% (ann %.1f%%) skew=%+.3f\n",
            length(r1), sd(r1), sd(r1) * sqrt(252), skewness(r1)))
cat(sprintf("     stage2 n=%d sd=%.2f%% (ann %.1f%%) skew=%+.3f\n",
            length(r2), sd(r2), sd(r2) * sqrt(252), skewness(r2)))

tab2 <- data.frame(
  test = c("Bai-Perron (BIC path)", paste0("Brown-Forsythe at ", bp_date),
           paste0("Brown-Forsythe at ", ANNOUNCE),
           sprintf("Monte-Carlo placebo (N=%d)", N_SIM)),
  statistic = c(sprintf("m*=%d; BIC=%.2f", m_best, min(bic_path)),
                sprintf("F=%.2f", F_break), sprintf("F=%.2f", F_ann),
                sprintf("%d/%d exceed", sum(sim >= F_break), N_SIM)),
  p_value = c(NA, p_break, p_ann, emp_p)
)
write.csv(tab2, "output/tables/table2_break_tests.csv", row.names = FALSE)

tab2b <- rbind(stage1 = stage_stats(r1), stage2 = stage_stats(r2))
write.csv(tab2b, "output/tables/table3_stage_statistics.csv")
