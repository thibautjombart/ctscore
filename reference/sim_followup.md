# Simulate follow-up for contact tracing data

Simulate daily visits to contacts in a `ctdata` object created by
[`make_ctdata()`](thibautjombart.github.io/ctscore/reference/make_ctdata.md)
or
[`sim_ctdata()`](thibautjombart.github.io/ctscore/reference/sim_ctdata.md).
All values in `last_visit_date` must be missing.

## Usage

``` r
sim_followup(
  x,
  delay = 1,
  duration = 21,
  coverage = 0,
  strategy = c("ctscore", "random", "backlog"),
  incub = NULL
)
```

## Arguments

- x:

  a `ctdata` object

- delay:

  Number of days from exposure to listing. A contact can first be
  visited on the day of listing. Defaults to 1 day.

- duration:

  Number of days from exposure to the last eligible day of follow-up.
  Defaults to 21 days.

- coverage:

  Expected proportion of eligible contacts visited each day. Defaults to
  0 (no visits).

- strategy:

  How to select contacts for visits. Defaults to `"ctscore"`. See
  Details for the available strategies.

- incub:

  Incubation period distribution for default `strategy = "ctscore"`.
  Supply probabilities for days 0, 1, 2, ... or a `distcrete` object, as
  in
  [`ctscore()`](thibautjombart.github.io/ctscore/reference/ctscore.md).

## Value

`x` with four columns updated in `linelist`:

- `last_visit_date` records the most recent visit without symptoms.

- `detection_date` records the first visit with symptoms.

- `ever_visited` indicates whether the contact received any visit.

- `detected` indicates whether symptoms were detected.

## Details

Contact tracing teams follow up with exposed individuals to check for
symptoms. Each exposure becomes known to the team `delay` days after it
occurs. This is the listing date.

A contact is eligible for follow-up from the listing date until
`duration` days after the exposure, inclusive.

If another exposure is listed during follow-up, the window extends to
`duration` days after the new exposure. If the previous window has
already closed, a new one opens on the listing date.

Each day, the simulation draws the number of visits from a binomial
distribution with the number of eligible contacts as the number of
trials and `coverage` as the probability of a visit.

The chosen `strategy` determines which eligible contacts are visited:

- `"ctscore"`: prioritises contacts with the highest scores, calculated
  using only exposures listed by that day.

- `"random"`: selects contacts at random.

- `"backlog"`: prioritises contacts whose current follow-up windows
  opened earliest.

A visit on or after symptom onset results in detection and ends
follow-up for that contact.

## See also

[`make_ctdata()`](thibautjombart.github.io/ctscore/reference/make_ctdata.md)
to create contact tracing data from existing data, or
[`sim_ctdata()`](thibautjombart.github.io/ctscore/reference/sim_ctdata.md)
to simulate them

## Author

Thibaut Jombart, Cyril Geismar

## Examples

``` r
sim_ctdata(
  n_contacts = 50,
  duration = 30,
  exposures_freq = list(low = 0.9, high = 0.1),
  infection_proba = list(low = 0.2, high = 0.95)
  ) |>
  sim_followup(delay = 7, coverage = 0.2, incub = c(0, 1)) |>
  plot()

```
