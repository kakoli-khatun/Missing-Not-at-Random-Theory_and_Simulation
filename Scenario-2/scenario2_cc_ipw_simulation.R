
# ============================================================
# Scenario 2: missingness depends on X and U, outcome on X only
#
# Missingness model: logit P(R = 1 | X, U) = beta0 + beta1*X + beta2*U
# Outcome model:     logit P(Y = 1 | X)    = gamma0 + gamma1*X
#
# Methods:
#   1. Complete Case (CC)
#   2. IPW, correctly specified weights (X and U)
#   3. IPW, misspecified weights (U omitted)
# ============================================================

set.seed(123)

simulate_scenario2 <- function(n = 500) {

  # Generate the data
  x <- rbinom(n, 1, 0.5)
  u <- rbinom(n, 1, 0.4)
  r <- rbinom(n, 1, plogis(-0.8 - 0.1 * x + 0.4 * u))
  y <- rbinom(n, 1, plogis(0.3 - 0.8 * x))

  # X is missing when r = 0
  x_seen <- ifelse(r == 1, x, NA)

  # Estimated probability of being observed
  p_hat     <- fitted(glm(r ~ x + u, family = binomial))  # correct
  p_hat_noU <- fitted(glm(r ~ x, family = binomial))      # U omitted

  # Three analyses (quasibinomial avoids the non-integer warning)
  cc      <- coef(glm(y ~ x_seen, family = binomial))
  ipw     <- coef(glm(y ~ x_seen, family = quasibinomial, weights = r / p_hat))
  ipw_noU <- coef(glm(y ~ x_seen, family = quasibinomial, weights = r / p_hat_noU))

  c(cc, ipw, ipw_noU, missing = mean(r == 0))
}

# Run 500 times: one column per run
results <- replicate(500, simulate_scenario2())

# The last row is the missingness rate, the other rows are estimates
missing_rate <- mean(results["missing", ])
estimates <- results[-nrow(results), ]

# Summarize
truth <- rep(c(0.3, -0.8), times = 3)

summary_table <- data.frame(
  method    = rep(c("CC", "IPW correct", "IPW without U"), each = 2),
  parameter = rep(c("gamma0", "gamma1"), times = 3),
  true      = truth,
  mean      = round(rowMeans(estimates), 3),
  bias      = round(rowMeans(estimates) - truth, 3),
  sd        = round(apply(estimates, 1, sd), 3),
  mse       = round(rowMeans((estimates - truth)^2), 3)
)

summary_table
missing_rate
