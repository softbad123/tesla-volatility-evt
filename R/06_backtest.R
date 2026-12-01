# ============================================================
#  06_backtest.R  --  Module 6: rolling out-of-sample VaR
#  Window W = 500 days, parameters re-estimated every 21 days.
#  Three model families x two confidence levels (95% / 99%).
#    normal  : rolling-window sd (static within each 21-day block)
#    garch_t : GARCH(1,1)-t conditional sigma, standardised t quantile
#    evt     : conditional sigma x GPD tail of standardised residuals
# ============================================================

bt_start <- i1 + VIRTUAL_W
oos_idx  <- (bt_start + 1):n
m_oos    <- length(oos_idx)
actual   <- r[oos_idx]

mk <- function() rep(NA_real_, m_oos)
VaR95 <- list(normal = mk(), garch_t = mk(), evt = mk())
VaR99 <- list(normal = mk(), garch_t = mk(), evt = mk())
ES95  <- list(evt = mk(), garch_t = mk(), normal = mk())

## recursive conditional variance under fixed parameters
cond_var <- function(x, mu, om, al, be) {
  s2 <- numeric(length(x)); s2[1] <- stats::var(x)
  for (i in seq(2, length(x))) s2[i] <- om + al * (x[i - 1] - mu)^2 + be * s2[i - 1]
  s2
}

## standardised Student-t quantile (unit variance)
qt_std <- function(p, nu) qt(p, df = nu) * sqrt((nu - 2) / nu)

pos <- 1L
for (t0 in seq(bt_start, n - 1L, by = REFIT_EVERY)) {
  win  <- r[(t0 - VIRTUAL_W + 1):t0]
  fit  <- try(ugarchfit(spec_sgarch(), data = win, solver = "hybrid"), silent = TRUE)
  if (inherits(fit, "try-error")) next
  cf <- coef(fit)
  mu <- cf[["mu"]]; om <- cf[["omega"]]; al <- cf[["alpha1"]]
  be <- cf[["beta1"]]; nu <- cf[["shape"]]

  s2_win <- cond_var(win, mu, om, al, be)
  z      <- (win - mu) / sqrt(s2_win)
  g      <- fit_gpd(-z)                       # GPD on standardised losses
  q95    <- pot_var_es(g, 0.95)
  q99    <- pot_var_es(g, 0.99)

  sd_w <- sd(win); mu_w <- mean(win)          # rolling-window normal benchmark
  ## one-step variance init as in the thesis appendix:
  ## s2 = omega + alpha*(last return - mu)^2 + beta*var(window)
  s2 <- om + al * (win[length(win)] - mu)^2 + be * stats::var(win)

  for (t in t0:min(t0 + REFIT_EVERY - 1L, n - 1L)) {
    s <- sqrt(s2)
    VaR95$normal[pos]  <- sd_w * qnorm(0.95) - mu_w
    VaR95$garch_t[pos] <- s * qt_std(0.95, nu) - mu
    VaR95$evt[pos]     <- s * q95[["VaR"]] - mu
    VaR99$normal[pos]  <- sd_w * qnorm(0.99) - mu_w
    VaR99$garch_t[pos] <- s * qt_std(0.99, nu) - mu
    VaR99$evt[pos]     <- s * q99[["VaR"]] - mu
    ES95$evt[pos]      <- s * q95[["ES"]] - mu
    ES95$normal[pos]   <- sd_w * dnorm(qnorm(0.95)) / 0.05 - mu_w
    s2 <- om + al * (r[t] - mu)^2 + be * s2
    pos <- pos + 1L
    if (pos > m_oos) break
  }
  if (pos > m_oos) break
}

## ---------------- coverage tests, implemented from scratch ----------------
## VaR is a positive loss threshold; hit indicator I(r_t < -VaR_t).
xlog <- function(cnt, p) if (cnt == 0) 0 else cnt * log(p)   # 0*log(0) := 0

kupiec <- function(hits, m, alpha) {
  p <- 1 - alpha                               # theoretical breach probability
  x <- sum(hits)
  if (x == 0) { lr <- -2 * m * log(1 - p); return(pchisq(lr, 1, lower.tail = FALSE)) }
  if (x == m) return(NA_real_)
  pi_hat <- x / m
  lr <- -2 * ((m - x) * log(1 - p) + x * log(p) -
              (m - x) * log(1 - pi_hat) - x * log(pi_hat))
  pchisq(lr, df = 1, lower.tail = FALSE)
}

christoffersen <- function(hits, alpha) {
  h  <- as.integer(hits)
  h1 <- h[-1]; h0 <- h[-length(h)]
  n00 <- sum(h1 == 0 & h0 == 0); n01 <- sum(h1 == 1 & h0 == 0)
  n10 <- sum(h1 == 0 & h0 == 1); n11 <- sum(h1 == 1 & h0 == 1)
  if (n00 + n01 == 0 || n10 + n11 == 0) return(NA_real_)
  p01 <- n01 / (n00 + n01); p11 <- n11 / (n10 + n11)
  pi  <- (n01 + n11) / length(h)
  if (pi %in% c(0, 1)) return(NA_real_)
  ll0 <- xlog(n00 + n10, 1 - pi) + xlog(n01 + n11, pi)
  ll1 <- xlog(n00, 1 - p01) + xlog(n01, p01) +
         xlog(n10, 1 - p11) + xlog(n11, p11)
  pchisq(-2 * (ll0 - ll1), df = 1, lower.tail = FALSE)
}

test_one <- function(v, es, alpha) {
  ok  <- is.finite(v)
  hit <- actual[ok] < -v[ok]
  es_ratio <- if (!is.null(es) && any(hit))
    mean(es[ok][hit]) / mean(-actual[ok][hit]) else NA_real_
  c(n = sum(ok), hits = sum(hit), rate = 100 * mean(hit),
    kupiec = kupiec(hit, sum(ok), alpha),
    chr = christoffersen(hit, alpha), es_ratio = es_ratio)
}

rows <- list()
for (lvl in c("95%", "99%")) {
  alpha <- if (lvl == "95%") 0.95 else 0.99
  for (mname in c("normal", "garch_t", "evt")) {
    v  <- if (lvl == "95%") VaR95[[mname]] else VaR99[[mname]]
    es <- if (lvl == "95%") ES95[[mname]] else NULL
    tt <- test_one(v, es, alpha)
    rows[[length(rows) + 1]] <- data.frame(
      level = lvl, model = mname, n = tt[["n"]], hits = tt[["hits"]],
      hit_rate = tt[["rate"]], kupiec_p = tt[["kupiec"]],
      chr_p = tt[["chr"]], es_ratio = tt[["es_ratio"]]
    )
  }
}
tab7 <- do.call(rbind, rows)
write.csv(tab7, "output/tables/table7_backtest.csv", row.names = FALSE)

cat(sprintf("[06] out-of-sample: %s -> %s | %d days (expected %.1f hits at 95%%, %.1f at 99%%)\n",
            as.character(dates[oos_idx[1]]), as.character(dates[n]), m_oos,
            m_oos * 0.05, m_oos * 0.01))
for (i in seq_len(nrow(tab7))) {
  d <- tab7[i, ]
  cat(sprintf("     %s %-8s hits = %3d (%.2f%%) | Kupiec p = %.4f | Chr p = %.4f%s\n",
              d$level, d$model, d$hits, d$hit_rate, d$kupiec_p, d$chr_p,
              if (is.finite(d$es_ratio)) sprintf(" | ES ratio = %.2f", d$es_ratio) else ""))
}

bt <- data.frame(date = dates[oos_idx], ret = actual,
                 VaR95_evt = VaR95$evt, VaR95_normal = VaR95$normal,
                 VaR95_garch_t = VaR95$garch_t, ES95_evt = ES95$evt,
                 VaR99_evt = VaR99$evt)
write.csv(bt, "output/tables/backtest_series.csv", row.names = FALSE)
