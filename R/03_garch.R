# ============================================================
#  03_garch.R  --  Module 3: sGARCH-t and GJR-t per stage
# ============================================================

spec_sgarch <- function() ugarchspec(
  variance.model = list(model = "sGARCH", garchOrder = c(1, 1)),
  mean.model     = list(armaOrder = c(0, 0), include.mean = TRUE),
  distribution.model = "std")

spec_gjr <- function() ugarchspec(
  variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)),
  mean.model     = list(armaOrder = c(0, 0), include.mean = TRUE),
  distribution.model = "std")

persistence <- function(cf, gjr = FALSE) {
  p <- cf[["alpha1"]] + cf[["beta1"]]
  if (gjr) p <- p + 0.5 * cf[["gamma1"]]
  unname(p)
}
half_life <- function(p) log(0.5) / log(p)

## se.coef in a uGARCHfit object carries no names: restore them by position
named_se <- function(f) { s <- f@fit$se.coef; names(s) <- names(coef(f)); s }

fit_both <- function(x, label) {
  f_sg  <- ugarchfit(spec_sgarch(), data = x, solver = "hybrid")
  f_gjr <- ugarchfit(spec_gjr(),    data = x, solver = "hybrid")
  cs <- coef(f_sg); cg <- coef(f_gjr)
  ps <- persistence(cs); pg <- persistence(cg, gjr = TRUE)
  z_gamma <- cg[["gamma1"]] / named_se(f_gjr)[["gamma1"]]

  cat(sprintf("[03] %s (n=%d)\n", label, length(x)))
  cat(sprintf("     sGARCH-t : mu=%8.4f omega=%8.4f alpha=%.4f beta=%.4f nu=%.2f | a+b=%.4f | t1/2=%.0f d\n",
              cs[["mu"]], cs[["omega"]], cs[["alpha1"]], cs[["beta1"]], cs[["shape"]],
              ps, half_life(ps)))
  cat(sprintf("     GJR-t    : mu=%8.4f omega=%8.4f alpha=%.4f beta=%.4f gamma=%+.4f (t=%.2f) nu=%.2f | a+b+g/2=%.4f | t1/2=%.0f d\n",
              cg[["mu"]], cg[["omega"]], cg[["alpha1"]], cg[["beta1"]],
              cg[["gamma1"]], z_gamma, cg[["shape"]], pg, half_life(pg)))

  data.frame(
    stage = label, model = c("sGARCH-t", "GJR-t"),
    mu    = c(cs[["mu"]],    cg[["mu"]]),
    omega = c(cs[["omega"]], cg[["omega"]]),
    alpha = c(cs[["alpha1"]], cg[["alpha1"]]),
    beta  = c(cs[["beta1"]],  cg[["beta1"]]),
    gamma = c(NA, cg[["gamma1"]]),
    nu    = c(cs[["shape"]], cg[["shape"]]),
    persistence = c(ps, pg),
    half_life_days = c(half_life(ps), half_life(pg))
  )
}

tab4 <- rbind(fit_both(r1, "stage1 retail-dominated"),
              fit_both(r2, "stage2 institutional"))
write.csv(tab4, "output/tables/table4_garch_parameters.csv", row.names = FALSE)
