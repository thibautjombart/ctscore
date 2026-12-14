test_that("random follow-up with coverage = 0 records nothing", {
  x <- sim_ctdata(
    n_contacts = 10, 
    duration = 30, 
    exposures_per_loc = list(default = 10), 
    infection_proba = list(default = 0.5)
  )
  y <- sim_followup(x, coverage = 0, strategy = "random")

  expect_true(all(is.na(y$linelist$last_visit_date)))
  expect_true(all(is.na(y$linelist$detection_date)))
})




test_that("random follow-up detects a symptomatic contact within its window", {
  ## contact A infected (onset day 12), contact B never infected; both exposed day 10
  x <- make_ctdata(
    exposures = tibble::tibble(
      contact_id    = c("A", "B"),
      date          = c(10, 10),
      exposure_type = "exposure"
    ),
    linelist = tibble::tibble(
      contact_id = c("A", "B"),
      infected   = c(TRUE, FALSE),
      onset_date = c(12, NA)
    ),
    infection_proba = list(exposure = 0.5)
  )

  ## coverage = 1 => everyone eligible visited every day
  y <- sim_followup(
    x,
    delay = 1,
    duration = 21,
    coverage = 1,
    strategy = "random"
  )
  a <- y$linelist[y$linelist$contact_id == "A", ]
  b <- y$linelist[y$linelist$contact_id == "B", ]

  ## A: window [11, 31]; seen asymptomatic on 11, detected on onset day 12
  expect_false(is.na(a$detection_date))
  expect_equal(a$detection_date, 12)
  expect_equal(a$last_visit_date, 11)
  expect_true(a$ever_visited)
  expect_true(a$detected)

  ## B: never symptomatic; visited to end of window, never detected
  expect_true(is.na(b$detection_date))
  expect_equal(b$last_visit_date, 31)
  expect_true(b$ever_visited)
  expect_false(b$detected)
  
})
