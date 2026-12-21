# Simulate follow-up for contact tracing data

This function adds simulated follow-up to a `ctdata` object as generated
by
[`make_ctdata()`](thibautjombart.github.io/ctscore/reference/make_ctdata.md)
or simulated via
[`sim_ctdata()`](thibautjombart.github.io/ctscore/reference/sim_ctdata.md).
If the object already has follow-up data, the function will issue an
error. The function simulates follow-up for each individual in the
`ctdata` object, based on the specified follow-up time and the
probability of being followed up. The function returns a modified
`ctdata` object with the simulated follow-up data added.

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

  an `integer` indicating the delay before each new follow-up window
  opens. Defaults to 1 day; i.e. visit can start the day after the first
  exposure

- duration:

  an `integer` indicating the number of days after the last exposure a
  contact should be followed for; usually determined according to the
  incubation time distribution; defaults to 21 days

- coverage:

  the expected proportion of contacts visited at any time step; defaults
  to 0 - no follow-up

- strategy:

  a `character` indicating the follow-up strategy to use in the
  simulations. Default is `"ctscore"`. See details section for more
  information.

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

Follow-up starts `delay` days after exposure and ends `duration` days
after the most recent exposure, inclusive. Re-exposure extends the
current follow-up window or starts a new one if the previous window has
expired, applying `delay` again. Each day the number of visits is drawn
from a binomial distribution with the number of eligible contacts and
probability `coverage`. A visit on or after symptom onset records a
detection and ends follow-up for that contact.

Available follow-up strategies (`strategy` argument) include:

- "ctscore": individuals are prioritized by highest ctscore every day of
  the simulation

- "random": individuals are visited at random every day of the
  simulation

- "backlog": individuals are prioritized by their earliest exposure
  date.

- "geo_random": locations are prioritized at random every day of the
  simulation; as many contacts as possible are visited in the first
  chosen location, then if capacity remains, in the second, third, etc.

- "geo_ctscore": geographic locations are prioritized according by
  highest ctscore every day of the simulation; as many contacts as
  possible are visited in the first chosen location, then if capacity
  remains, in the second, third, etc.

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
