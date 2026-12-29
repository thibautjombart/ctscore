test_that("followup_random() samples eligible contacts without replacement", {
  eligible <- tibble::tibble(contact_id = c("A", "B", "C", "D"))

  set.seed(23)
  ids <- followup_random(eligible, n_visited = 3)

  expect_length(ids, 3)
  expect_true(all(ids %in% eligible$contact_id))
  expect_length(unique(ids), 3)
})

test_that("followup_random() can select any eligible contact", {
  eligible <- tibble::tibble(contact_id = c("A", "B", "C"))

  set.seed(23)
  ids <- replicate(20, followup_random(eligible, n_visited = 1))

  expect_setequal(unique(ids), eligible$contact_id)
})
