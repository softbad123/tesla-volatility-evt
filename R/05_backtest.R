# ============================================================
#  05_backtest.R  --  Module 5: 252-day out-of-sample VaR / ES
#                     with Kupiec and Christoffersen tests
# ============================================================
#  Protocol
#    in-sample  : stage 2 excluding the last TEST_WIN observations
#    out-sample : the last TEST_WIN observations of stage 2
#    sigma_t    : ROLLING one-step-ahead forecast (moving window,
#                 re-estimated every REFIT_EVERY days)
#    EVT params : estimated once on the in-sample standardised residuals
#
#  The abridged appendix snippet used tail(sigma(fit_p2_full), 252),
#  i.e. the in-sample fitted sigma. That is not an out-of-sample test,
#  so this repository uses the rolling forecast instead and reports the
#  static-forecast variant as a sensitivity check.

REFIT_EVERY <- 5L

n2     <- length(ret_p2)
is_idx <- seq_len(n2 - TEST_WIN)
os_idx <- (n2 - TEST_WIN + 1):n2
actual <- ret_p2[os_idx]

fit_is <- ugarchfit(make_spec(), data = ret_p2[is_idx], solver = "hybrid")
evt_is <- evt_fit(fit_is)

## ---- EVT quantile of the standardised loss distribution ----
xi <- evt_is$xi; beta <- evt_is$beta; u <- evt_is$u
Nu <- evt_is$n_high; n <- evt_is$n
z_var <- u + (beta / xi) * (((n / Nu) * (1 - ALPHA_VAR))^(-xi) - 1)
z_es  <- (z_var + beta - xi * u) / (1 - xi)
mu    <- as.numeric(coef(fit_is)["mu"])

## ---- 1. rolling one-step-ahead volatility forecast ----
roll <- ugarchroll(make_spec(), data = ret_p2, n.ahead = 1,
                   forecast.length = TEST_WIN, refit.every = REFIT_EVERY,
                   refit.window = "moving", window.size = n2 - TEST_WIN,
                   calculate.VaR = FALSE, keep.coef = FALSE)
sigma_roll <- as.numeric(roll@forecast$density$Sigma)

## ---- 2. static forecast, kept as a sensitivity check ----
sigma_static <- as.numeric(sigma(ugarchforecast(fit_is, n.ahead = TEST_WIN)))

## ---- 3. naive benchmark: rolling historical sd, Gaussian quantile ----
sigma_naive <- sapply(os_idx, function(i) sd(ret_p2[max(1, i - TEST_WIN):(i - 1)]))

models <- list(
  "sGARCH-EVT (rolling)"  = mu - sigma_roll   * z_var,
  "sGARCH-EVT (static)"   = mu - sigma_static * z_var,
  "naive hist-sd + normal" = mu - sigma_naive * qnorm(ALPHA_VAR)
)

res <- lapply(models, function(v) {
  vt <- rugarch::VaRTest(alpha = 1 - ALPHA_VAR, actual = actual, VaR = as.numeric(v))
  data.frame(actual_exceed = vt$actual.exceed,
             kupiec_LR = vt$uc.LRstat, kupiec_p = vt$uc.LRp,
             chr_LR    = vt$cc.LRstat, chr_p    = vt$cc.LRp)
})
tab5 <- do.call(rbind, res)
tab5 <- cbind(model = names(models),
              expected_exceed = round(TEST_WIN * (1 - ALPHA_VAR), 1),
              tab5, row.names = NULL)
write.csv(tab5, "output/tables/table5_var_backtest.csv", row.names = FALSE)

cat(sprintf("[05] window = %d days | EVT threshold u = %.4f | expected hits = %.1f\n",
            TEST_WIN, u, TEST_WIN * (1 - ALPHA_VAR)))
for (i in seq_len(nrow(tab5))) {
  cat(sprintf("     %-23s hits = %2d | Kupiec p = %.4f | Christoffersen p = %.4f\n",
              tab5$model[i], tab5$actual_exceed[i],
              tab5$kupiec_p[i], tab5$chr_p[i]))
}

## ---- backtest series for plotting ----
bt <- data.frame(date = index(ret)[os_idx], ret = as.numeric(actual),
                 VaR = as.numeric(models[[1]]), ES = mu - sigma_roll * z_es,
                 VaR_static = as.numeric(models[[2]]),
                 VaR_naive  = as.numeric(models[[3]]))
write.csv(bt, "output/tables/backtest_series.csv", row.names = FALSE)
