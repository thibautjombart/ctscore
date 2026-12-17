#' Select contacts with the highest scores for one day of follow-up
#'
#' @author Cyril Geismar
#' @inheritParams sim_followup
#' @param eligible A table of eligible contacts and their last visit dates.
#' @param n_visited Number of contacts to visit today.
#' @param t Current simulation day.
#' @return A vector of contact IDs, with ties broken at random.
#' @noRd
`_followup_ctscore` <- function(eligible, n_visited, x, t, incub) {
  ## Score only eligible contacts using exposures known today.
  x$linelist <- eligible
  x$exposures <- x$exposures |>
    dplyr::filter(date <= .env$t) |>
    dplyr::semi_join(eligible, by = "contact_id")

  x <- x |>
    ctscore(incub = incub, current_date = t) |>
    add_ctscore(x = x, score = _)

  ## Visit the highest scores first, breaking ties at random.
  x$linelist |>
    dplyr::arrange(dplyr::desc(score), sample.int(dplyr::n())) |>
    dplyr::slice_head(n = n_visited) |>
    dplyr::pull(contact_id)
}
