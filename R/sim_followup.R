#' Simulate follow-up for contact tracing data
#'
#' Simulate daily visits to contacts in a `ctdata` object created by
#' [make_ctdata()] or [sim_ctdata()]. All values in `last_visit_date`
#' must be missing.
#'
#' @author Thibaut Jombart, Cyril Geismar
#' @export
#' @importFrom stats rbinom
#'
#' @seealso [make_ctdata()] to create contact tracing data from existing data,
#' or [sim_ctdata()] to simulate them
#'
#' @param x a `ctdata` object
#'
#' @param delay Number of days from exposure to listing. A contact can
#'   first be visited on the day of listing. Defaults to 1 day.
#'
#' @param duration Number of days from exposure to the last eligible
#'   day of follow-up. Defaults to 21 days.
#'
#' @param coverage Expected proportion of eligible contacts visited each
#'   day. Defaults to 0 (no visits).
#'
#' @param strategy How to select contacts for visits. Defaults to
#'   `"ctscore"`. See Details for the available strategies.
#'
#' @param incub Incubation period distribution for default `strategy = "ctscore"`.
#'   Supply probabilities for days 0, 1, 2, ... or a `distcrete` object,
#'   as in [ctscore()].
#'
#' @return `x` with four columns updated in `linelist`:
#' - `last_visit_date` records the most recent visit without symptoms.
#' - `detection_date` records the first visit with symptoms.
#' - `ever_visited` indicates whether the contact received any visit.
#' - `detected` indicates whether symptoms were detected.
#'
#' @details
#' Contact tracing teams follow up with exposed individuals to check for
#' symptoms. Each exposure becomes known to the team `delay` days after
#' it occurs. This is the listing date.
#'
#' A contact is eligible for follow-up from the listing date until
#' `duration` days after the exposure, inclusive.
#'
#' If another exposure is listed during follow-up, the window extends
#' to `duration` days after the new exposure. If the previous window has
#' already closed, a new one opens on the listing date.
#'
#' Each day, the simulation draws the number of visits from a binomial
#' distribution with the number of eligible contacts as the number of
#' trials and `coverage` as the probability of a visit.
#'
#' The chosen `strategy` determines which eligible contacts are visited:
#'
#' - `"ctscore"`: prioritises contacts with the highest scores, calculated
#'   using only exposures listed by that day.
#' - `"random"`: selects contacts at random.
#' - `"backlog"`: prioritises contacts whose current follow-up windows
#'   opened earliest.
#'
#' A visit on or after symptom onset results in detection and ends
#' follow-up for that contact.
#'
#' @examples
#' sim_ctdata(
#'   n_contacts = 50,
#'   duration = 30,
#'   exposures_freq = list(low = 0.9, high = 0.1),
#'   infection_proba = list(low = 0.2, high = 0.95)
#'   ) |>
#'   sim_followup(delay = 7, coverage = 0.2, incub = c(0, 1)) |>
#'   plot()
#'
sim_followup <- function(
  x,
  delay = 1,
  duration = 21,
  coverage = 0,
  strategy = c("ctscore", "random", "backlog"),
  incub = NULL
) {
  if (!inherits(x, "ctdata")) {
    stop("x must be a ctdata object")
  }
  delay <- process_duration(delay, "delay", strictly_positive = TRUE)
  duration <- process_duration(duration, "duration", strictly_positive = TRUE)
  coverage <- process_proportion(coverage, "coverage")
  strategy <- match.arg(strategy)

  if (strategy == "ctscore" && is.null(incub)) {
    stop('`incub` is required for strategy = "ctscore"', call. = FALSE)
  }
  if (any(!is.na(x$linelist$last_visit_date))) {
    stop(
      "Follow-up already exists in this ctdata object. All values in `last_visit_date` must be NA.",
      call. = FALSE
    )
  }

  ## Convert exposure dates to integer days for simulation and scoring
  original_dates <- x$exposures$date
  x$exposures$date <- as.integer(original_dates)

  ## Start each exposed contact with an empty follow-up window
  ct <- x$exposures |>
    dplyr::distinct(contact_id) |>
    dplyr::left_join(
      dplyr::select(x$linelist, contact_id, onset_date),
      by = "contact_id"
    ) |>
    dplyr::mutate(
      opens = Inf,
      closes = -Inf,
      last_visit_date = NA_real_,
      detection_date = NA_real_
    )

  ## Simulate from the first listing to the last possible visit
  follow_period <- if (delay > duration) {
    integer(0)
  } else {
    seq.int(
      min(x$exposures$date) + delay,
      max(x$exposures$date) + duration
    )
  }

  for (t in follow_period) {
    ## Identify exposures listed today and the contacts they affect
    exposure_day <- t - delay
    listed_ids <- x$exposures$contact_id[x$exposures$date == exposure_day]
    listed_contacts <- ct$contact_id %in% listed_ids

    ## Keep the original opening date when extending an active window
    new_window <- listed_contacts & t > ct$closes
    ct$opens[new_window] <- t
    ct$closes[listed_contacts] <- exposure_day + duration

    eligible <- ct[
      is_eligible(t, ct$opens, ct$closes, ct$detection_date),
      c("contact_id", "opens", "last_visit_date")
    ]

    if (nrow(eligible) == 0L) {
      next
    }

    n_visited <- rbinom(1L, nrow(eligible), coverage)
    if (n_visited == 0L) {
      next
    }

    ## Score eligible contacts using only exposures listed by today
    if (strategy == "ctscore") {
      today <- x
      today$linelist <- eligible
      today$exposures <- x$exposures |>
        dplyr::filter(date <= .env$exposure_day) |>
        dplyr::semi_join(eligible, by = "contact_id")

      scores <- ctscore(today, incub = incub, current_date = t)
      eligible <- add_ctscore(today, scores)$linelist
    }

    visit_ids <- switch(
      strategy,
      ctscore = followup_ctscore(eligible, n_visited),
      random = followup_random(eligible, n_visited),
      backlog = followup_backlog(eligible, n_visited)
    )

    ## A visit on or after symptom onset ends follow-up
    visited <- ct$contact_id %in% visit_ids
    symptomatic <- !is.na(ct$onset_date) & ct$onset_date <= t

    ct$detection_date[visited & symptomatic] <- t
    ct$last_visit_date[visited & !symptomatic] <- t
  }

  ## Preserve linelist order, including contacts without exposures
  idx <- match(x$linelist$contact_id, ct$contact_id)
  x$linelist <- dplyr::mutate(
    x$linelist,
    last_visit_date = .env$ct$last_visit_date[.env$idx],
    detection_date = .env$ct$detection_date[.env$idx],
    ever_visited = !is.na(last_visit_date) | !is.na(detection_date),
    detected = !is.na(detection_date)
  )

  ## Restore the original date format
  x$exposures$date <- original_dates

  if (inherits(original_dates, "Date")) {
    x$linelist$last_visit_date <- as.Date(x$linelist$last_visit_date)
    x$linelist$detection_date <- as.Date(x$linelist$detection_date)
  }
  x
}
