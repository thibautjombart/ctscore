#' Select contacts with the highest scores for one day of follow-up
#'
#' @author Cyril Geismar
#' @param eligible A table of eligible contacts with `contact_id`, `opens`
#'   (the first eligible day) and `last_visit_date`.
#' @param n_visited Number of contacts to visit today.
#' @param x A `ctdata` object.
#' @param t Current simulation day.
#' @param incub Incubation period distribution.
#' Supply probabilities for days 0, 1, 2, ... or a `distcrete` object,
#' as in [ctscore()].
#' @return A vector of contact IDs to visit.
#' @noRd
`_followup_ctscore` <- function(eligible, n_visited, x, t, incub) {
  ## Exposures that have occurred by day t
  known_exposures <- dplyr::filter(x$exposures, date <= .env$t)

  ## Restrict data to eligible contacts
  x$linelist <- eligible
  x$exposures <- dplyr::semi_join(
    known_exposures,
    eligible,
    by = "contact_id"
  )

  ## Calculate and attach scores
  scores <- ctscore(x, incub = incub, current_date = t)
  x <- add_ctscore(x, score = scores)

  ## Visit the highest scores first, breaking ties at random.
  tie_breaker <- sample.int(nrow(x$linelist))
  ranked <- dplyr::arrange(
    x$linelist,
    dplyr::desc(score),
    .env$tie_breaker
  )

  ## Select contacts to visit
  visited <- dplyr::slice_head(ranked, n = n_visited)
  visited$contact_id
}
