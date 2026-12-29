#' Select contacts at random for one day of follow-up
#'
#' @author Cyril Geismar
#' @param eligible A data frame of contacts eligible for a visit today,
#'   containing `contact_id`.
#' @param n_visited Number of contacts to visit today.
#' @return A vector of contact IDs to visit.
#' @noRd
followup_random <- function(eligible, n_visited) {
  eligible |>
    dplyr::slice_sample(n = n_visited) |>
    dplyr::pull(contact_id)
}
