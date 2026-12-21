x <- make_ctdata(
  exposures = data.frame(
    contact_id = c("A", "B", "B"),
    date = c(1, 2, 3),
    exposure_type = "normal"
  ),
  linelist = data.frame(
    contact_id = c("A", "B", "C"),
    infected = c(TRUE, FALSE, FALSE),
    onset_date = c(2, NA, NA)
  ),
  infection_proba = list(normal = 0.5)
)

## Check that follow-up preserves the original linelist order.
x$linelist <- x$linelist[c(2, 3, 1), ]

test_that("sim_followup() issues correct errors", {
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

  expect_error(sim_followup(x, strategy = "unknown"), "ctscore.*random.*backlog")
})

test_that("sim_followup() rejects existing follow-up dates", {
  x$linelist$last_visit_date[1] <- 1

  expect_error(sim_followup(x, strategy = "random"), "last_visit_date")
})

test_that("sim_followup() records no visits when coverage is zero", {
  for (strategy in c("random", "ctscore", "backlog")) {
    y <- sim_followup(x, coverage = 0, strategy = strategy, incub = c(0, 1))

    expect_true(all(is.na(y$linelist$last_visit_date)))
    expect_true(all(is.na(y$linelist$detection_date)))
    expect_false(any(y$linelist$ever_visited))
    expect_false(any(y$linelist$detected))
  }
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
    expect_identical(y$linelist$ever_visited, c(TRUE, TRUE))
    expect_identical(y$linelist$detected, c(TRUE, FALSE))

    scores <- ctscore(y, incub = c(0, 0.25, 0.5, 0.25), current_date = day + 3)
    expect_equal(scores, c(A = 0.8, B = 0.8))
  }
})

test_that("sim_followup() uses ctscore by default", {
  incub <- c(0, 0.25, 0.5, 0.25)
  set.seed(2)
  default <- sim_followup(x, duration = 2, coverage = 0.5, incub = incub)
  set.seed(2)
  scored <- sim_followup(
    x, duration = 2, coverage = 0.5, strategy = "ctscore", incub = incub
  )

  expect_identical(default, scored)
})

test_that("only the ctscore strategy requires incub", {
  expect_error(sim_followup(x), "incub")
  expect_error(sim_followup(x, strategy = "ctscore"), "incub")
  expect_no_error(sim_followup(x, strategy = "random", coverage = 1))
  expect_no_error(sim_followup(x, strategy = "backlog", coverage = 1))
})

test_that("all strategies use the same follow-up windows and detection rules", {
  for (strategy in c("random", "ctscore", "backlog")) {
    y <- sim_followup(
      x,
      delay = 2,
      duration = 3,
      coverage = 1,
      strategy = strategy,
      incub = c(0, 0.25, 0.5, 0.25)
    )

    ## B is followed through day 6. C has no exposures. A is detected
    ## at the first eligible visit on day 3 and leaves follow-up.
    expect_identical(y$linelist$contact_id, c("B", "C", "A"))
    expect_equal(y$linelist$last_visit_date, c(6, NA, NA))
    expect_equal(y$linelist$detection_date, c(NA, NA, 3))
    expect_identical(y$linelist$ever_visited, c(TRUE, FALSE, TRUE))
    expect_identical(y$linelist$detected, c(FALSE, FALSE, TRUE))
  }
})

test_that("repeated exposures extend or restart follow-up", {
  x <- make_ctdata(
    exposures = data.frame(
      contact_id = c("A", "B", "B", "C", "C", "D", "D", "E", "E"),
      date = c(1, 1, 10, 1, 22, 1, 40, 1, 40),
      exposure_type = "default"
    ),
    linelist = data.frame(
      contact_id = LETTERS[1:5],
      infected = c(FALSE, FALSE, TRUE, TRUE, TRUE),
      onset_date = c(NA, NA, 23, 23, 2)
    )
  )

  y <- sim_followup(x, coverage = 1, strategy = "random")

  ## C is re-exposed on the closing day. D develops symptoms in the gap
  ## and is detected when follow-up resumes. E was already detected.
  expect_equal(y$linelist$last_visit_date, c(22, 31, 22, 22, NA))
  expect_equal(y$linelist$detection_date, c(NA, NA, 23, 41, 2))
})
