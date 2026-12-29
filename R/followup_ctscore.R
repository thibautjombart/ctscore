#' Select contacts with the highest scores for one day of follow-up
#'
#' @author Cyril Geismar
#' @param eligible A data frame of contacts eligible for a visit today,
#'   containing `contact_id` and `score` (the current contact tracing score).
#' @param n_visited Number of contacts to visit today.
#' @return A vector of contact IDs to visit.
#' @noRd
followup_ctscore <- function(eligible, n_visited) {
  ## Break ties at random
  eligible |>
    dplyr::arrange(dplyr::desc(score), sample.int(dplyr::n())) |>
    dplyr::slice_head(n = n_visited) |>
    dplyr::pull(contact_id)
}
