#' Test sample proportion against expectation
#'
#' Checks whether the observed proportion in a binary vector is consistent
#' with a specified probability p using a normal approximation to the
#' binomial sampling distribution.
#'
#' Assumes independent Bernoulli trials and sufficiently large n.
#'
#' @param x Binary vector (0/1) of observed outcomes.
#' @param p True success probability under the data-generating process.
#' @param z Number of standard errors used as acceptance threshold.
expect_proportion <- function(x, p, z = 5) {
  n <- length(x)
  se <- sqrt(p * (1 - p) / n)
  expect_lt(abs(mean(x) - p), z * se)
}

#' Test sample mean against expectation
#'
#' Checks whether the observed sample mean is consistent with a specified
#' mean mu given a known variance sigma2, using a normal approximation to
#' the sampling distribution of the mean.
#'
#' Assumes independent observations, known variance, and sufficiently large n.
#'
#' @param x Numeric vector of observations.
#' @param mu True mean under the data-generating process.
#' @param sigma2 Known variance of the data-generating process.
#' @param z Number of standard errors used as acceptance threshold.
expect_mean <- function(x, mu, sigma2, z = 5) {
  n <- length(x)
  se <- sqrt(sigma2 / n)
  expect_lt(abs(mean(x) - mu), z * se)
}


##########################
## Input validation:
##########################

test_that("sim_ctdata rejects invalid inputs", {
  ## naming conventions
  expect_error(
    sim_ctdata(10, 10, infection_proba = list(0.1, b = 0.2)),
    "named lists for `infection_proba`"
  )

  expect_error(
    sim_ctdata(
      10,
      20,
      locations = list(A = 1),
      exposures_per_loc = list(A = 1, B = 1)
    ),
    "same names"
  )

  expect_error(
    sim_ctdata(
      infection_proba = list(a = 0.1, b = 0.2),
      exposures_freq = list(a = 1, c = 1)
    ),
    "same names"
  )

  ## values must be in range
  expect_error(sim_ctdata(0, 10), "`n_contacts` must")
  expect_error(sim_ctdata(10, 0), "`duration` must")

  expect_error(
    sim_ctdata(10, 10, infection_proba = list(default = 1.5)),
    "\\[0, 1\\]"
  )

  expect_error(
    sim_ctdata(10, 10, exposures_per_loc = list(default = 20)),
    "between 1 and"
  )
})


##########################
## Output validation:
##########################

test_that("infection status and onset are internally consistent", {
  set.seed(1)
  sim <- sim_ctdata(
    n_contacts = 1000,
    duration = 50,
    exposures_per_loc = list(A = 3, B = 3),
    locations = list(A = 0.5, B = 0.5),
    infection_proba = list(default = 0.5)
  )
  ll <- sim$linelist

  ## at least one contact is infected under the default probability
  expect_true(any(ll$infected))

  ## onset_date is recorded exactly for infected contacts
  expect_false(all(is.na(ll$onset_date[ll$infected])))
  expect_true(all(is.na(ll$onset_date[!ll$infected])))

  ## infection_date follows the same NA pattern as onset_date
  expect_true(all(is.na(ll$infection_date[!ll$infected])))
  expect_false(all(is.na(ll$infection_date[ll$infected])))

  ## onset_date is on/after the infection date
  expect_true(all(ll$onset_date[ll$infected] >= ll$infection_date[ll$infected]))

  ## no infection (and no onset) when the probability is zero
  sim0 <- sim_ctdata(
    n_contacts = 1000,
    duration = 50,
    infection_proba = list(default = 0)
  )
  expect_false(any(sim0$linelist$infected))
  expect_true(all(is.na(sim0$linelist$onset_date)))
  expect_true(all(is.na(sim0$linelist$infection_date)))
})


test_that("type_proba are respected", {
  sim <- sim_ctdata(
    n_contacts = 200,
    duration = 30,
    infection_proba = list(a = 0.5, b = 0.5),
    exposures_freq = list(b = 0, a = 1)
  )
  expect_true(all(sim$exposures$exposure_type == "a"))
})


test_that("exposures_per_loc are respected", {
  set.seed(1)
  n_exp <- 1L + rpois(1000, 3)
  ## exposures are never censored, so every drawn exposure yields one row
  sim <- sim_ctdata(
    n_contacts = 1000,
    duration = 50,
    exposures_per_loc = list(default = n_exp),
    infection_proba = list(default = 0),
    locations_freq = list(default = 1)
  )
  per_contact <- as.numeric(table(sim$exposures$contact_id))
  expect_mean(per_contact, mean(n_exp), var(n_exp))
})

test_that("infection_proba are respected", {
  set.seed(1)
  p <- list(low = 0.1, high = 0.9)
  ## one exposure per contact -> P(infected) is exactly that type's probability
  sim <- sim_ctdata(
    n_contacts = 1000,
    duration = 25,
    incub = 1,
    exposures_per_loc = list(default = 1),
    infection_proba = p,
    exposures_freq = list(low = 0.5, high = 0.5)
  )
  flat <- as_tibble(sim)
  for (type in names(p)) {
    expect_proportion(flat$infected[flat$exposure_type == type], p[[type]])
  }
})

test_that("locations are respected", {
  set.seed(1)
  locs <- list(
    A = 0.5,
    B = 0.2,
    C = 0.2,
    D = 0.1
  )

  ## one exposure per location so every contact contributes a single row
  sim <- sim_ctdata(
    n_contacts = 500,
    duration = 10,
    exposures_per_loc = list(
      A = 1,
      B = 1,
      C = 1,
      D = 1
    ),
    infection_proba = list(default = 0),
    locations = locs
  )
  shares <- unlist(locs)
  for (loc in names(locs)) {
    expect_proportion(sim$linelist$location == loc, shares[[loc]])
  }
})

##########################
## Compatibility with ctscore():
##########################

test_that("sim_ctdata returns a ctdata usable by ctscore", {
  set.seed(1)
  n_contacts <- 50
  sim <- sim_ctdata(n_contacts = n_contacts, duration = 10)

  ## check class and required columns
  expect_s3_class(sim, "ctdata")
  expect_identical(names(sim$risk), c("exposure_type", "infection_proba"))
  expect_true(all(
    c("infected", "infection_date", "onset_date") %in% names(sim$linelist)
  ))

  sc <- ctscore(sim, incub = c(1, 2, 3, 4, 5, 6, 7), current_date = 31)
  expect_length(sc, n_contacts)
  expect_true(all(sc >= 0 & sc <= 1))
})
