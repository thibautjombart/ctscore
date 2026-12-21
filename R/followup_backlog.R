#' Select eligible contacts in order of first exposure
#'
#' @author Cyril Geismar
#' @param eligible A table of eligible contacts with `contact_id`, `opens`
#'   (the first eligible day) and `last_visit_date`.
#' @param n_visited Number of contacts to visit today.
#' @return A vector of contact IDs to visit.
#' @noRd
`_followup_backlog` <- function(eligible, n_visited) {
  ## The same delay applies to everyone, so opens preserves first exposure order.
  tie_breaker <- sample.int(nrow(eligible))
  ranked <- dplyr::arrange(eligible, opens, .env$tie_breaker)

  visited <- dplyr::slice_head(ranked, n = n_visited)
  visited$contact_id
}
