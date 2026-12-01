# ============================================================
#  02_breaks.R  --  Module 2: endogenous structural break
#                   Bai-Perron + Levene + Monte-Carlo placebo
# ============================================================

abs_r  <- abs(as.numeric(ret))
ts_abs <- ts(abs_r)

## ---------------- 1. Bai-Perron, number of breaks chosen by BIC ----------------
## m = 0 has no breakpoint object, so its BIC comes from the null regression.
bic_null <- BIC(lm(abs_r ~ 1))
bic_m    <- sapply(seq_len(MAX_BREAKS), function(m)
  BIC(tryCatch(breakpoints(ts_abs ~ 1, breaks = m, h = H_TRIM),
               error = function(e) breakpoints(ts_abs ~ 1, h = H_TRIM))))
bic_path <- c(bic_null, bic_m)

m_best <- which.min(bic_path) - 1L
if (m_best < 1L) stop("BIC selects no break; the pipeline assumes >= 1 break.")
bp_obj <- breakpoints(ts_abs ~ 1, breaks = m_best, h = H_TRIM)

bp_idx  <- bp_obj$breakpoints[1]
bp_date <- index(ret)[bp_idx]

## ---------------- 2. Levene test of variance homogeneity ----------------
grp <- factor(ifelse(index(ret) < bp_date, "stage1", "stage2"))
lv  <- leveneTest(as.numeric(ret) ~ grp)
real_f <- as.numeric(lv[["F value"]][1])
lv_p   <- as.numeric(lv[["Pr(>F)"]][1])

var_by_stage <- tapply(as.numeric(ret), grp, var)

## ---------------- 3. Monte-Carlo time placebo test (N = 500) ----------------
set.seed(SEED)
valid_idx  <- 300:(length(ret) - 300)
sim_f      <- numeric(N_SIM)
for (i in seq_len(N_SIM)) {
  k   <- sample(valid_idx, 1)
  g   <- factor(ifelse(seq_along(as.numeric(ret)) < k, "stage1", "stage2"))
  sim_f[i] <- as.numeric(leveneTest(as.numeric(ret) ~ g)[["F value"]][1])
}
emp_p <- sum(sim_f >= real_f) / N_SIM

## ---------------- 4. Chow test at the prior announcement date ----------------
prior_date <- as.Date("2020-11-16")
chow <- tryCatch({
  pt <- which.max(index(ret) >= prior_date)
  ct <- sctest(abs_r ~ 1, type = "Chow", point = pt)
  c(F = unname(ct$statistic), p = unname(ct$p.value))
}, error = function(e) c(F = NA_real_, p = NA_real_))

cat(sprintf("[02] BIC-selected breaks = %d | break date = %s\n", m_best, bp_date))
cat(sprintf("     Levene F = %.2f (p = %.4f) | var %.4f -> %.4f\n",
            real_f, lv_p, var_by_stage[1], var_by_stage[2]))
cat(sprintf("     placebo: %d/%d random breaks exceed real F -> empirical p = %.4f\n",
            sum(sim_f >= real_f), N_SIM, emp_p))
cat(sprintf("     Chow at prior date %s: F = %.2f (p = %.4f)\n",
            prior_date, chow["F"], chow["p"]))

tab2 <- data.frame(
  test      = c("Bai-Perron (BIC path)", "Chow (prior announcement)",
                "Levene (stage split)", "Monte-Carlo placebo (N=500)"),
  statistic = c(paste0("breaks=", m_best, "; BIC=", round(min(bic_path), 2)),
                sprintf("F=%.2f", chow["F"]), sprintf("F=%.2f", real_f),
                sprintf("emp. p=%.4f", emp_p)),
  p_value   = c(NA, chow["p"], lv_p, emp_p),
  decision  = c(paste("break at", bp_date), "reject stability",
                "reject variance homogeneity",
                ifelse(emp_p < 0.05, "reject random break",
                       "cannot reject at 5%"))
)
write.csv(tab2, "output/tables/table2_break_tests.csv", row.names = FALSE)

## ---------------- stage subsamples ----------------
ret_p1 <- as.numeric(ret)[1:bp_idx]
ret_p2 <- as.numeric(ret)[(bp_idx + 1):length(ret)]
