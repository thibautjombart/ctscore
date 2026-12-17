x <- make_ctdata(
  exposures = data.frame(
    contact_id = c("A", "A", "B", "C"),
    date = c(1, 3, 1, 1),
    exposure_type = c("low", "high", "high", "high")
  ),
  infection_proba = list(low = 0.2, high = 0.8)
)
incub <- c(0, 0.25, 0.5, 0.25)

test_that("_followup_ctscore() ranks eligible contacts using exposures to date", {
  ## Only B and A are eligible, in a different order from the exposures.
  eligible <- x$linelist[c(2, 1), ]

  ## B ranks first on day 2. A moves ahead after the second exposure.
  expect_identical(
    `_followup_ctscore`(eligible, n_visited = 2, x, t = 2, incub),
    c("B", "A")
  )
  expect_identical(
    `_followup_ctscore`(eligible, n_visited = 1, x, t = 6, incub),
    "A"
  )
})

test_that("_followup_ctscore() breaks ties at random", {
  ## B and C share the highest score on day 2.
  set.seed(23)
  ids <- replicate(10, `_followup_ctscore`(x$linelist, 1, x, 2, incub))

  expect_length(ids, 10)
  expect_setequal(unique(ids), c("B", "C"))
})

test_that("a symptom-free visit can change tomorrow's priority", {
  day <- as.Date("2026-12-14")
  x <- make_ctdata(
    exposures = data.frame(
      contact_id = c("A", "B"),
      date = day,
      exposure_type = c("high", "normal")
    ),
    linelist = data.frame(
      contact_id = c("A", "B"),
      infected = c(FALSE, TRUE),
      onset_date = day + c(NA, 2)
    ),
    infection_proba = list(high = 0.8, normal = 0.75)
  )

  ## One visit each day. A ranks first on day 2, then B on day 3.
  set.seed(4)
  y <- sim_followup(
    x,
    duration = 2,
    coverage = 0.5,
    strategy = "ctscore",
    incub = incub
  )

  expect_identical(y$linelist$last_visit_date, day + c(1, NA))
  expect_identical(y$linelist$detection_date, day + c(NA, 2))
  expect_identical(y$linelist$ever_visited, c(TRUE, TRUE))
  expect_identical(y$linelist$detected, c(FALSE, TRUE))
})
