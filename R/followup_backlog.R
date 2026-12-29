#' Select contacts whose current follow-up windows opened earliest
#'
#' @author Cyril Geismar
#' @param eligible A data frame of contacts eligible for a visit today,
#'   containing `contact_id` and `opens` (the start of the current
#'   follow-up window).
#' @param n_visited Number of contacts to visit today.
#' @return A vector of contact IDs to visit.
#' @noRd
followup_backlog <- function(eligible, n_visited) {
  ## Break ties at random
  eligible |>
    dplyr::arrange(opens, sample.int(dplyr::n())) |>
    dplyr::slice_head(n = n_visited) |>
    dplyr::pull(contact_id)
}
