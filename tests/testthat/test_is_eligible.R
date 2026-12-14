test_that("is_eligible() includes both ends of the follow-up window", {
  expect_false(is_eligible(t = 1, opens = 2, closes = 4, detection_date = NA))
  expect_true(is_eligible(t = 2, opens = 2, closes = 4, detection_date = NA))
  expect_true(is_eligible(t = 3, opens = 2, closes = 4, detection_date = NA))
  expect_true(is_eligible(t = 4, opens = 2, closes = 4, detection_date = NA))
  expect_false(is_eligible(t = 5, opens = 2, closes = 4, detection_date = NA))
})

test_that("is_eligible() excludes contacts with a recorded detection", {
  res <- is_eligible(
    t = 3,
    opens = c(2, 2),
    closes = c(4, 4),
    detection_date = c(NA, 3)
  )

  expect_identical(res, c(TRUE, FALSE))
})
