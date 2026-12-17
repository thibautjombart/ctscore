test_that("sim_followup() issues correct errors", {
  x <- sim_ctdata(5, duration = 10)

  msg <- "x must be a ctdata object"
  expect_error(sim_followup("lkjdsf"), msg)

  msg <- "'delay' must be numeric"
  expect_error(sim_followup(x, delay = NA), msg)

  msg <- "'delay' must be finite"
  expect_error(sim_followup(x, delay = Inf), msg)

  msg <- "'delay' must be strictly positive"
  expect_error(sim_followup(x, delay = 0), msg)

  msg <- "'duration' must be numeric"
  expect_error(sim_followup(x, duration = NA), msg)

  msg <- "'duration' must be finite"
  expect_error(sim_followup(x, duration = Inf), msg)

  msg <- "'duration' must be strictly positive"
  expect_error(sim_followup(x, duration = 0), msg)

  msg <- "'coverage' must be a single value"
  expect_error(sim_followup(x, coverage = NULL), msg)

  msg <- "'coverage' must be finite"
  expect_error(sim_followup(x, coverage = Inf), msg)

  msg <- "'coverage' must be >= 0"
  expect_error(sim_followup(x, coverage = -3), msg)

  msg <- "'coverage' must be <= 1"
  expect_error(sim_followup(x, coverage = 1.123), msg)
})

test_that("sim_followup() preserves calendar dates and integer days", {
  for (day in list(1, as.Date("2026-12-14"))) {
    x <- make_ctdata(
      exposures = data.frame(
        contact_id = c("A", "B"),
        date = day,
        exposure_type = "high"
      ),
      linelist = data.frame(
        contact_id = c("A", "B"),
        infected = c(TRUE, FALSE),
        onset_date = day + c(2, NA)
      ),
      infection_proba = list(high = 0.8)
    )

    y <- sim_followup(x, strategy = "random", coverage = 1, duration = 2)

    expect_identical(y$exposures, x$exposures)
    expect_identical(y$linelist$onset_date, x$linelist$onset_date)
    expect_identical(y$linelist$last_visit_date, day + c(1, 2))
    expect_identical(y$linelist$detection_date, day + c(2, NA))

    scores <- ctscore(y, incub = c(0, 0.25, 0.5, 0.25), current_date = day + 3)
    expect_equal(scores, c(A = 0.8, B = 0.8))
  }
})
