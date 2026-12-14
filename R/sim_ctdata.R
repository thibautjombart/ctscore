#' Simulate contact tracing data
#'
#' Simulate contact tracing data for a set of contacts. A contact has one or
#' more exposures, each with a probability of causing infection. Infected
#' contacts develop symptoms after an incubation period.
#'
#' @author Cyril Geismar
#'
#' @export
#'
#' @param n_contacts An `integer` indicating the number of contacts to simulate.
#'   No default.
#' 
#' @param duration An `integer` indicating the length of the simulated time
#'   window in days. No default.
#' 
#' @param incub An `integer` vector of incubation periods (days), sampled with
#'   replacement. Defaults to 1, i.e. all incubations are 1 day.
#'
#' @param locations_freq Named list giving the relative frequency of each
#'   location among simulated contacts. Defaults to a single location called
#'   'default'.
#'
#' @param exposures_freq Named list giving the relative frequency of each type
#'   of exposure. Defaults to a single type of exposure called 'default'.
#' 
#' @param exposures_per_loc Named list giving the number of exposures per
#'   contact for each location. An `integer` vector can be specified per
#'   location, in which case numbers are sampled with replacement for each
#'   contact. The names of the list must match the names of `locations_freq`.
#'   Defaults to the location 'default' having a single exposure per contact.
#' 
#' @param infection_proba Named list giving the probability of infection for
#'   each exposure type. Names must match the names of `exposures_freq`.
#'   Defaults to a single exposure type called 'default' with probability 0 (no
#'   transmission).
#' 
#' @return A `ctdata` object.
#'
#' @seealso [make_ctdata()] to create a `ctdata` object from real data.
#'
#' @examples
#' x <- sim_ctdata(
#'   n_contacts = 10,
#'   duration = 30,
#'   incub = 1,
#'   locations_freq = list(cityA = 0.8, cityB = 0.2),
#'   exposures_freq = list(household = 0.7, funeral = 0.3),
#'   exposures_per_loc = list(cityA = 2, cityB = c(2, 2, 3, 4, 5, 10)),
#'   infection_proba = list(household = 0.2, funeral = 0.4)
#' )
#' head(x)
#' class(x)
sim_ctdata <- function(n_contacts,
                       duration,
                       incub = 1,
                       locations_freq = list(default = 1),
                       exposures_freq = list(default = 1),
                       exposures_per_loc = list(default = 1),
                       infection_proba = list(default = 0)
                       ) {
  ## Input validation
  ## `locations_freq`/`exposures_per_loc` are keyed by location,
  ## `infection_proba`/ `exposures_freq` by exposure type
  is_named_list <- function(x) {
    is.list(x) &&
      length(x) > 0L && !is.null(names(x)) && all(nzchar(names(x)))
  }

  if (!is_named_list(locations_freq) ||
    !is_named_list(exposures_per_loc) ||
    !is_named_list(infection_proba)) {
    stop("`locations_freq`, `exposures_per_loc` and `infection_proba` must be named lists")
  }
  if (!setequal(names(locations_freq), names(exposures_per_loc))) {
    stop("`locations_freq` and `exposures_per_loc` must have the same names")
  }
  if (!is.null(exposures_freq)) {
    if (!is_named_list(exposures_freq)) {
      stop("`exposures_freq` must be a named list")
    }
    if (!setequal(names(infection_proba), names(exposures_freq))) {
      stop("`infection_proba` and `exposures_freq` must have the same names")
    }
  }

  ## Check that numeric inputs are valid
  if (!is.numeric(n_contacts) ||
    length(n_contacts) != 1L ||
    n_contacts < 1 ||
    !is.numeric(duration) ||
    length(duration) != 1L ||
    duration < 1) {
    stop("`n_contacts` and `duration` must each be a single positive integer")
  }
  if (!is.numeric(incub) || length(incub) < 1L || any(incub < 0)) {
    stop("`incub` must be a non-empty vector of non-negative integers")
  }
  if (any(unlist(infection_proba) < 0) ||
    any(unlist(infection_proba) > 1)) {
    stop("`infection_proba` values must be probabilities in [0, 1]")
  }
  if (any(unlist(exposures_per_loc) < 1) ||
    any(unlist(exposures_per_loc) > duration)) {
    stop("`exposures_per_loc` values must be integers between 1 and `duration`")
  }

  ## sample() behaves differently when x is a vector of length 1 vs >1.
  ## Sample indices instead, then subset x.
  resample <- function(x, n) {
    x[sample.int(length(x), n, replace = TRUE)]
  }

  dist <- list(
    incub = resample(incub, n_contacts),
    exposures_per_loc = lapply(exposures_per_loc, resample, n = n_contacts)
  )

  exposures <- names(infection_proba)
  ## TODO: the reordering here is not ideal, would be best to either do it in
  ## the input validation, or issue an error if the order of the named lists 
  ## are not identical
  exp_freq <- unlist(exposures_freq)[names(infection_proba)]
  
  one_ct <- function(id) {
    l <- sample(names(locations_freq), 1, prob = unlist(locations_freq))
    k <- resample(dist$exposures_per_loc[[l]], 1)
    te <- sort(sample(1:duration, k, replace = FALSE)) # only one exposure per day
    exposure_type <- sample(
      exposures,
      k,
      replace = TRUE,
      prob = exp_freq
    )
    pi_e <- calculate_p_infection(unlist(infection_proba[exposure_type]))

    ## Sample the exposure responsible for infection (NA = not infected)
    k_inf <- sample(c(seq_along(pi_e), NA), 1, prob = c(pi_e, 1 - sum(pi_e)))
    infected <- !is.na(k_inf)
    t_inf <- if (infected) te[k_inf] else NA_real_
    t_ons <- if (infected) te[k_inf] + dist$incub[id] else NA_real_

    data.frame(
      contact_id = id,
      date = te,
      exposure_type = exposure_type,
      location = l,
      infected = infected,
      infection_date = t_inf,
      onset_date = t_ons,
      stringsAsFactors = FALSE
    )
  }

  ct <- do.call(rbind, lapply(seq_len(n_contacts), one_ct))

  out <- make_ctdata(
    exposures = ct[c("contact_id", "date", "exposure_type")],
    linelist = unique(ct[c(
      "contact_id", "location",
      "infected", "infection_date", "onset_date"
    )]),
    infection_proba = infection_proba[unique(ct$exposure_type)]
  )

  out
}
