# ============================================================
#  03_sgarchx.R  --  Module 3: sGARCH(-X) with QMLE + news impact curve
# ============================================================

## ---------------- 1. mean equation: ARMA order chosen by BIC ----------------
best_arima <- auto.arima(as.numeric(ret), stationary = TRUE,
                         seasonal = FALSE, ic = "bic")
p_ord <- best_arima$arma[1]
q_ord <- best_arima$arma[2]

## ---------------- 2. optional exogenous event matrix (sGARCH-X) --------------
## The thesis builds a 4-dimensional polarity matrix
##   EH extreme-positive / NH normal-positive / EL extreme-negative / NL normal-negative
## from news-text polarity and the volume surge ratio (VSR).
## That matrix is NOT shipped with the thesis, so it is off by default.
## Supply data/news_events.csv with columns
##   Date, polarity (-1/0/1), is_extreme (0/1), vsr (numeric)
## and set USE_X <- TRUE in 00_setup.R to enable the X part.
build_events <- function(file = "data/news_events.csv") {
  if (!file.exists(file)) return(NULL)
  ev <- read.csv(file, stringsAsFactors = FALSE)
  ev$Date <- as.Date(ev$Date)
  ev <- ev[ev$Date %in% index(ret), ]
  X <- matrix(0, nrow = length(ret), ncol = 4,
              dimnames = list(NULL, c("EH", "NH", "EL", "NL")))
  pos <- match(ev$Date, index(ret))
  ext <- ev$is_extreme == 1
  X[pos[ext & ev$polarity > 0], "EH"] <- 1
  X[pos[ext & ev$polarity < 0], "EL"] <- 1
  X[pos[!ext & ev$polarity > 0], "NH"] <- 1
  X[pos[!ext & ev$polarity < 0], "NL"] <- 1
  X
}

X_all <- if (USE_X) build_events() else NULL
if (USE_X && is.null(X_all))
  message("USE_X = TRUE but data/news_events.csv not found -> falling back to plain sGARCH")

## ---------------- 3. model specification ----------------
make_spec <- function(X = NULL) {
  ugarchspec(
    variance.model = list(model = "sGARCH", garchOrder = c(1, 1),
                          external.regressors = X),
    mean.model     = list(armaOrder = c(p_ord, q_ord), include.mean = TRUE),
    distribution.model = "std"
  )
}

fit_full <- ugarchfit(make_spec(X_all), data = as.numeric(ret), solver = "hybrid")

## ---------------- 4. news impact curve ----------------
ni <- newsimpact(fit_full)

## ---------------- 5. stage-wise fits ----------------
fit_p1 <- ugarchfit(make_spec(), data = ret_p1, solver = "hybrid")
fit_p2 <- ugarchfit(make_spec(), data = ret_p2, solver = "hybrid")

persistence <- function(f) {
  cf <- coef(f)
  sum(cf[grep("^alpha|^beta", names(cf))])
}

cat(sprintf("[03] ARMA(%d,%d)-sGARCH(1,1)-std | full-sample fit\n", p_ord, q_ord))
print(round(coef(fit_full), 6))
cat(sprintf("     persistence alpha+beta = %.4f (stage1 %.4f / stage2 %.4f)\n",
            persistence(fit_full), persistence(fit_p1), persistence(fit_p2)))

tab3 <- data.frame(
  parameter = names(coef(fit_full)),
  full  = as.numeric(coef(fit_full)),
  stage1 = as.numeric(coef(fit_p1)),
  stage2 = as.numeric(coef(fit_p2))
)
write.csv(tab3, "output/tables/table3_sgarch_parameters.csv", row.names = FALSE)
