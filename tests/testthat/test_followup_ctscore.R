test_that("followup_ctscore() selects the highest scores first", {
  eligible <- tibble::tibble(
    contact_id = c("A", "B", "C"),
    score = c(0.2, 0.8, 0.5)
  )

  expect_identical(followup_ctscore(eligible, n_visited = 2), c("B", "C"))
})

test_that("followup_ctscore() breaks ties at random", {
  eligible <- tibble::tibble(
    contact_id = c("A", "B", "C"),
    score = c(0.2, 0.8, 0.8)
  )

  set.seed(23)
  ids <- replicate(10, followup_ctscore(eligible, n_visited = 1))
  expect_setequal(unique(ids), c("B", "C"))
})

test_that("sim_followup() scores an exposure only once it is listed", {
  x <- make_ctdata(
    exposures = data.frame(
      contact_id = c("A", "A", "B"),
      date = c(1, 2, 1),
      exposure_type = c("low", "high", "medium")
    ),
    linelist = data.frame(
      contact_id = c("A", "B"),
      infected = TRUE,
      onset_date = 4
    ),
    infection_proba = list(low = 0.2, medium = 0.4, high = 0.9)
  )

  ## B ranks first on day 3. A's high-risk exposure is listed on day 4.
  set.seed(4)
  y <- sim_followup(
    x,
    delay = 2,
    duration = 3,
    coverage = 0.5,
    incub = c(0, 0.25, 0.5, 0.25)
  )

  expect_identical(y$linelist$last_visit_date, c(NA, 3))
  expect_identical(y$linelist$detection_date, c(4, NA))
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
    incub = c(0, 0.25, 0.5, 0.25)
  )

  expect_identical(y$linelist$last_visit_date, day + c(1, NA))
  expect_identical(y$linelist$detection_date, day + c(NA, 2))
  expect_identical(y$linelist$ever_visited, c(TRUE, TRUE))
  expect_identical(y$linelist$detected, c(FALSE, TRUE))
})
