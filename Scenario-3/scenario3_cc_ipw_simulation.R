# ============================================================
# Scenario 3: missingness and outcome both depend on X and U
#
# Missingness model: logit P(R = 1 | X, U) = beta0 + beta1*X + beta2*U
# Outcome model:     logit P(Y = 1 | X, U) = gamma0 + gamma1*X + gamma2*U
#
# Methods:
#   1. CC, correct outcome model (X and U)
#   2. IPW, correct outcome model, correct weights
#   3. IPW, correct outcome model, weights without U
#   4. CC, outcome model without U
#   5. IPW, outcome model without U, correct weights
#   6. IPW, outcome model without U, weights without U
# ============================================================

set.seed(123)

simulate_scenario3 <- function(n = 500) {

  # Generate the data
  x <- rbinom(n, 1, 0.5)
  u <- rbinom(n, 1, 0.4)
  r <- rbinom(n, 1, plogis(-0.8 - 0.1 * x + 0.4 * u))
  y <- rbinom(n, 1, plogis(0.3 - 0.8 * x + 0.5 * u))

  # X and U are missing when r = 0
  x_seen <- ifelse(r == 1, x, NA)
  u_seen <- ifelse(r == 1, u, NA)

  # Weights from the estimated probability of being observed
  w     <- r / fitted(glm(r ~ x + u, family = binomial))  # correct
  w_noU <- r / fitted(glm(r ~ x, family = binomial))      # U omitted

  # Correct outcome model (quasibinomial avoids the non-integer warning)
  m1 <- coef(glm(y ~ x_seen + u_seen, family = binomial))
  m2 <- coef(glm(y ~ x_seen + u_seen, family = quasibinomial, weights = w))
  m3 <- coef(glm(y ~ x_seen + u_seen, family = quasibinomial, weights = w_noU))

  # Misspecified outcome model: U omitted
  m4 <- coef(glm(y ~ x_seen, family = binomial))
  m5 <- coef(glm(y ~ x_seen, family = quasibinomial, weights = w))
  m6 <- coef(glm(y ~ x_seen, family = quasibinomial, weights = w_noU))

  c(m1, m2, m3, m4, m5, m6, missing = mean(r == 0))
}

# Run 500 times: one column per run
results <- replicate(500, simulate_scenario3())

# The last row is the missingness rate, the other rows are estimates
missing_rate <- mean(results["missing", ])
estimates <- results[-nrow(results), ]

# Summarize: methods 1-3 have three parameters, methods 4-6 have two
truth <- c(rep(c(0.3, -0.8, 0.5), times = 3), rep(c(0.3, -0.8), times = 3))

summary_table <- data.frame(
  outcome_model = rep(c("X and U", "X only"), times = c(9, 6)),
  method        = c(rep(c("CC", "IPW correct", "IPW without U"), each = 3),
                    rep(c("CC", "IPW correct", "IPW without U"), each = 2)),
  parameter     = c(rep(c("gamma0", "gamma1", "gamma2"), times = 3),
                    rep(c("gamma0", "gamma1"), times = 3)),
  true          = truth,
  mean          = round(rowMeans(estimates), 3),
  bias          = round(rowMeans(estimates) - truth, 3),
  sd            = round(apply(estimates, 1, sd), 3),
  mse           = round(rowMeans((estimates - truth)^2), 3)
)

summary_table
missing_rate
