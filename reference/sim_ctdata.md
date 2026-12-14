# Simulate contact tracing data

Simulate contact tracing data for a set of contacts. A contact has one
or more exposures, each with a probability of causing infection.
Infected contacts develop symptoms after an incubation period.

## Usage

``` r
sim_ctdata(
  n_contacts,
  duration,
  incub = 1,
  locations_freq = list(default = 1),
  exposures_freq = list(default = 1),
  exposures_per_loc = list(default = 1),
  infection_proba = list(default = 0)
)
```

## Arguments

- n_contacts:

  An `integer` indicating the number of contacts to simulate. No
  default.

- duration:

  An `integer` indicating the length of the simulated time window in
  days. No default.

- incub:

  An `integer` vector of incubation periods (days), sampled with
  replacement. Defaults to 1, i.e. all incubations are 1 day.

- locations_freq:

  Named list giving the relative frequency of each location among
  simulated contacts. Defaults to a single location called 'default'.

- exposures_freq:

  Named list giving the relative frequency of each type of exposure.
  Defaults to a single type of exposure called 'default'.

- exposures_per_loc:

  Named list giving the number of exposures per contact for each
  location. An `integer` vector can be specified per location, in which
  case numbers are sampled with replacement for each contact. The names
  of the list must match the names of `locations_freq`. Defaults to the
  location 'default' having a single exposure per contact.

- infection_proba:

  Named list giving the probability of infection for each exposure type.
  Names must match the names of `exposures_freq`. Defaults to a single
  exposure type called 'default' with probability 0 (no transmission).

## Value

A `ctdata` object.

## See also

[`make_ctdata()`](thibautjombart.github.io/ctscore/reference/make_ctdata.md)
to create a `ctdata` object from real data.

## Author

Cyril Geismar

## Examples

``` r
x <- sim_ctdata(
  n_contacts = 10,
  duration = 30,
  incub = 1,
  locations_freq = list(cityA = 0.8, cityB = 0.2),
  exposures_freq = list(household = 0.7, funeral = 0.3),
  exposures_per_loc = list(cityA = 2, cityB = c(2, 2, 3, 4, 5, 10)),
  infection_proba = list(household = 0.2, funeral = 0.4)
)
head(x)
#> $linelist
#> # A tibble: 10 × 6
#>    contact_id location last_visit_date infected onset_date infection_date
#>    <chr>      <chr>              <dbl> <lgl>         <dbl>          <dbl>
#>  1 1          cityA                 NA FALSE            NA             NA
#>  2 10         cityA                 NA TRUE             21             20
#>  3 2          cityA                 NA FALSE            NA             NA
#>  4 3          cityA                 NA TRUE              9              8
#>  5 4          cityA                 NA FALSE            NA             NA
#>  6 5          cityA                 NA TRUE             23             22
#>  7 6          cityA                 NA TRUE              6              5
#>  8 7          cityA                 NA FALSE            NA             NA
#>  9 8          cityA                 NA TRUE              3              2
#> 10 9          cityA                 NA TRUE             31             30
#> 
#> $exposures
#> # A tibble: 20 × 3
#>    contact_id  date exposure_type
#>    <chr>      <int> <chr>        
#>  1 1              2 household    
#>  2 1              3 funeral      
#>  3 10            20 household    
#>  4 10            23 funeral      
#>  5 2              1 household    
#>  6 2             10 funeral      
#>  7 3              2 household    
#>  8 3              8 funeral      
#>  9 4              9 funeral      
#> 10 4             10 funeral      
#> 11 5             22 household    
#> 12 5             28 household    
#> 13 6              5 household    
#> 14 6             17 household    
#> 15 7              5 funeral      
#> 16 7             23 household    
#> 17 8              2 household    
#> 18 8             24 funeral      
#> 19 9             13 household    
#> 20 9             30 funeral      
#> 
#> $risk
#> # A tibble: 2 × 2
#>   exposure_type infection_proba
#>   <chr>                   <dbl>
#> 1 funeral                   0.4
#> 2 household                 0.2
#> 
class(x)
#> [1] "ctdata"
```
