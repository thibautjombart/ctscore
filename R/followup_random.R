#' Select contacts at random for one day of follow-up
#'
#' @author Cyril Geismar
#' @param eligible A table of eligible contacts and their last visit dates.
#' @param n_visited Number of contacts to visit today.
#' @return A vector of contact IDs to followup.
#' @noRd
`_followup_random` <- function(eligible, n_visited) {
  visited <- dplyr::slice_sample(eligible, n = n_visited)
  visited$contact_id
}
