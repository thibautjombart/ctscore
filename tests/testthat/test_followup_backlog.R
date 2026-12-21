test_that("backlog prioritises the earliest exposures regardless of visits", {
  eligible <- tibble::tibble(
    contact_id = c("A", "B", "C"),
    opens = c(5, 3, 4),
    last_visit_date = c(NA, 9, 8)
  )

  expect_identical(
    `_followup_backlog`(eligible, n_visited = 2),
    c("B", "C")
  )
})

test_that("backlog breaks ties randomly among the earliest exposures", {
  eligible <- tibble::tibble(
    contact_id = c("A", "B", "C"),
    opens = c(2, 2, 3),
    last_visit_date = c(4, NA, NA)
  )

  set.seed(48)
  ids <- replicate(20, `_followup_backlog`(eligible, n_visited = 1))

  expect_setequal(unique(ids), c("A", "B"))
})
