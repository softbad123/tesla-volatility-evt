# ============================================================
#  05_evt.R  --  Module 5: POT-GPD tail, static VaR / ES
#  GPD is fitted to RAW losses (percent), as in the revised thesis.
# ============================================================

fit_gpd <- function(losses, q = POT_Q) {
  u  <- as.numeric(quantile(losses, q))
  g  <- fpot(losses, threshold = u, std.err = TRUE)
  list(u = u, n = length(losses), Nu = sum(losses > u),
       xi = as.numeric(g$estimate["shape"]),
       beta = as.numeric(g$estimate["scale"]),
       se_xi = as.numeric(g$std.err["shape"]))
}

pot_var_es <- function(p, alpha) {
  with(p, {
    var <- u + (beta / xi) * (((n / Nu) * (1 - alpha))^(-xi) - 1)
    es  <- (var + beta - xi * u) / (1 - xi)
    c(VaR = var, ES = es)
  })
}

g1 <- fit_gpd(-r1)
g2 <- fit_gpd(-r2)

z_xi <- (g2$xi - g1$xi) / sqrt(g1$se_xi^2 + g2$se_xi^2)
p_xi <- 2 * pnorm(-abs(z_xi))

cat(sprintf("[05] stage1: u = %.3f | Nu = %d/%d | xi = %+.3f (se %.3f) | beta = %.3f\n",
            g1$u, g1$Nu, g1$n, g1$xi, g1$se_xi, g1$beta))
cat(sprintf("     stage2: u = %.3f | Nu = %d/%d | xi = %+.3f (se %.3f) | beta = %.3f\n",
            g2$u, g2$Nu, g2$n, g2$xi, g2$se_xi, g2$beta))
cat(sprintf("     H0: xi1 = xi2 -> z = %.2f, p = %.3f (not significant at 5%% means tails did NOT get heavier)\n",
            z_xi, p_xi))

rows <- list()
for (s in c("stage1", "stage2")) {
  p <- if (s == "stage1") g1 else g2
  for (a in ALPHAS) {
    v <- pot_var_es(p, a)
    rows[[length(rows) + 1]] <- data.frame(
      stage = s, alpha = a,
      VaR_pct = v[["VaR"]], ES_pct = v[["ES"]]
    )
    cat(sprintf("     %s alpha=%.1f%%  VaR = %.2f%%  ES = %.2f%%\n",
                s, a * 100, v[["VaR"]], v[["ES"]]))
  }
}
tab6 <- do.call(rbind, rows)
write.csv(tab6, "output/tables/table6_evt_var_es.csv", row.names = FALSE)
write.csv(data.frame(xi1 = g1$xi, se1 = g1$se_xi, xi2 = g2$xi, se2 = g2$se_xi,
                     z = z_xi, p = p_xi, delta_xi = g2$xi - g1$xi),
          "output/tables/table6b_xi_difference.csv", row.names = FALSE)
