#' Validate inputs for sim_ctdata
#'
#' @inheritParams sim_ctdata
#' @return Exposure sampling weights in the order of `names(infection_proba)`,
#'   or `NULL` for uniform sampling when `exposures_freq` is `NULL`.
#' @noRd
process_sim_ctdata_inputs <- function(
  n_contacts,
  duration,
  incub,
  locations_freq,
  exposures_freq,
  exposures_per_loc,
  infection_proba
) {
  check_named_list <- function(x, arg) {
    labels <- names(x)
    if (
      !is.list(x) ||
        !length(x) ||
        is.null(labels) ||
        anyNA(labels) ||
        any(labels == "")
    ) {
      stop(sprintf("Use non-empty named lists for `%s`", arg), call. = FALSE)
    }
  }

  check_matching_names <- function(x, reference, arg, ref_arg) {
    missing <- setdiff(names(reference), names(x))
    extra <- setdiff(names(x), names(reference))
    if (length(missing) || length(extra)) {
      details <- c(
        if (length(missing)) paste("missing", toString(missing)),
        if (length(extra)) paste("unexpected", toString(extra))
      )
      msg <- sprintf("`%s` must have the same names as `%s`", arg, ref_arg)
      stop(
        paste(msg, paste(details, collapse = ", "), sep = ": "),
        call. = FALSE
      )
    }
  }

  check_named_list(locations_freq, "locations_freq")
  check_named_list(exposures_per_loc, "exposures_per_loc")
  check_named_list(infection_proba, "infection_proba")
  check_matching_names(
    exposures_per_loc,
    locations_freq,
    "exposures_per_loc",
    "locations_freq"
  )
  if (!is.null(exposures_freq)) {
    check_named_list(exposures_freq, "exposures_freq")
    check_matching_names(
      exposures_freq,
      infection_proba,
      "exposures_freq",
      "infection_proba"
    )
  }

  check_count <- function(x, arg) {
    if (!is.numeric(x) || length(x) != 1L || is.na(x) || x < 1) {
      stop(
        sprintf("`%s` must be a single numeric value of at least 1", arg),
        call. = FALSE
      )
    }
  }
  check_count(n_contacts, "n_contacts")
  check_count(duration, "duration")
  if (!is.numeric(incub) || !length(incub) || anyNA(incub) || any(incub < 0)) {
    stop(
      "`incub` must be a non-empty vector of non-negative numbers",
      call. = FALSE
    )
  }

  for (i in seq_along(infection_proba)) {
    p <- infection_proba[[i]]
    if (anyNA(p) || any(p < 0 | p > 1)) {
      msg <- sprintf(
        "`infection_proba` values for '%s' must be in [0, 1]",
        names(infection_proba)[i]
      )
      stop(msg, call. = FALSE)
    }
  }
  for (i in seq_along(exposures_per_loc)) {
    counts <- exposures_per_loc[[i]]
    if (anyNA(counts) || any(counts < 1 | counts > duration)) {
      msg <- sprintf(
        "`exposures_per_loc` values for '%s' must be between 1 and `duration`",
        names(exposures_per_loc)[i]
      )
      stop(msg, call. = FALSE)
    }
  }

  unlist(exposures_freq)[names(infection_proba)]
}
