# ============================================================
#  04_evt.R  --  Module 4: POT-GPD tail reconstruction per stage
# ============================================================

## Peaks-over-threshold on the negative standardized residuals ("losses").
## For each stage we keep (xi = shape, beta = scale, se_xi).
evt_fit <- function(fit, q = POT_Q) {
  L <- -as.numeric(residuals(fit, standardize = TRUE))
  L <- L[is.finite(L)]
  u <- as.numeric(quantile(L, q))
  g <- fpot(L, threshold = u, std.err = TRUE)
  list(losses = L, u = u,
       xi   = as.numeric(g$estimate["shape"]),
       beta = as.numeric(g$estimate["scale"]),
       se_xi = as.numeric(g$std.err["shape"]),
       n_high = sum(L > u), n = length(L), obj = g)
}

evt1 <- evt_fit(fit_p1)
evt2 <- evt_fit(fit_p2)

## two-sided normal Z test on the difference of tail indices
z_stat <- (evt2$xi - evt1$xi) / sqrt(evt1$se_xi^2 + evt2$se_xi^2)
p_z    <- 2 * pnorm(-abs(z_stat))

cat(sprintf("[04] stage1: xi = %+.4f (se %.4f), beta = %.4f, exceedances = %d/%d\n",
            evt1$xi, evt1$se_xi, evt1$beta, evt1$n_high, evt1$n))
cat(sprintf("     stage2: xi = %+.4f (se %.4f), beta = %.4f, exceedances = %d/%d\n",
            evt2$xi, evt2$se_xi, evt2$beta, evt2$n_high, evt2$n))
cat(sprintf("     H0: xi_stage1 = xi_stage2 -> Z = %.4f, p = %.4f\n", z_stat, p_z))

tab4 <- data.frame(
  stage = c("stage1 (retail-dominated)", "stage2 (institutional)"),
  xi = c(evt1$xi, evt2$xi), se_xi = c(evt1$se_xi, evt2$se_xi),
  beta = c(evt1$beta, evt2$beta),
  threshold = c(evt1$u, evt2$u),
  exceedances = c(evt1$n_high, evt2$n_high),
  n = c(evt1$n, evt2$n)
)
write.csv(tab4, "output/tables/table4_evt_gpd.csv", row.names = FALSE)
write.csv(data.frame(z_stat = z_stat, p_value = p_z),
          "output/tables/table4b_xi_difference_test.csv", row.names = FALSE)
