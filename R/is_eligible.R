#' Check which contacts are eligible for follow-up
#'
#' @author Cyril Geismar
#'
#' @param t Current simulation day.
#' @param opens,closes Vectors giving the first and last eligible follow-up
#'   days for each contact, respectively. Both endpoints are inclusive.
#' @param detection_date Vector of detection days, with `NA` for contacts
#'   whose detection has not been recorded.
#' @return A logical vector with one value per contact. A contact is eligible
#'   when `t` falls within its follow-up window and its detection day is missing.
#' @keywords internal
#' @noRd
is_eligible <- function(t, opens, closes, detection_date) {
  t >= opens & t <= closes & is.na(detection_date)
}
