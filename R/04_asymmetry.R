# ============================================================
#  04_asymmetry.R  --  Module 4: directional asymmetry
#                      semivariance ratio, large-move counts, Engle-Ng
# ============================================================

## ---------------- 1. semivariance ratio RS-/RS+ with bootstrap CI ----------
semi_ratio <- function(x) mean(pmin(x, 0)^2) / mean(pmax(x, 0)^2)

boot_ratio <- function(x, B = N_BOOT) {
  set.seed(SEED + 1L)
  v <- replicate(B, semi_ratio(sample(x, length(x), replace = TRUE)))
  as.numeric(quantile(v, c(0.025, 0.975), na.rm = TRUE))
}

## ---------------- 2. Engle-Ng sign and size bias test ----------
engle_ng <- function(x) {
  e  <- x - mean(x)
  sq <- e^2
  sh <- as.numeric(e[-length(e)] < 0)
  X  <- cbind(1, sh, sh * e[-length(e)], (1 - sh) * e[-length(e)])
  y  <- sq[-1]
  fit <- lm(y ~ X - 1)
  sse <- sum(residuals(fit)^2); sst <- sum((y - mean(y))^2)
  df2 <- length(y) - 4
  F   <- ((sst - sse) / 3) / (sse / df2)
  c(F = F, p = pf(F, 3, df2, lower.tail = FALSE))
}

## ---------------- 3. large-move frequencies ----------
move_counts <- function(x, thr) {
  up <- sum(x >=  thr); dn <- sum(x <= -thr)
  bt <- binom.test(up, up + dn, 0.5)
  c(up = up, down = dn, p = bt$p.value)
}

res <- lapply(list(stage1 = r1, stage2 = r2), function(x) {
  ci   <- boot_ratio(x)
  en   <- engle_ng(x)
  m5   <- move_counts(x, 5)
  m10  <- move_counts(x, 10)
  data.frame(
    n = length(x),
    semi_ratio = semi_ratio(x), semi_lo = ci[1], semi_hi = ci[2],
    up5 = m5[["up"]], down5 = m5[["down"]], p5 = m5[["p"]],
    up10 = m10[["up"]], down10 = m10[["down"]], p10 = m10[["p"]],
    engle_ng_F = en[["F"]], engle_ng_p = en[["p"]]
  )
})
tab5 <- do.call(rbind, res)

for (s in rownames(tab5)) {
  d <- tab5[s, ]
  cat(sprintf("[04] %s | RS-/RS+ = %.3f [%.3f, %.3f]\n",
              s, d$semi_ratio, d$semi_lo, d$semi_hi))
  cat(sprintf("     >=5%%: up %d / down %d (binomial p = %.3f) | >=10%%: up %d / down %d (p = %.3f)\n",
              d$up5, d$down5, d$p5, d$up10, d$down10, d$p10))
  cat(sprintf("     Engle-Ng F = %.2f (p = %.3f)\n", d$engle_ng_F, d$engle_ng_p))
}

write.csv(tab5, "output/tables/table5_asymmetry.csv")
