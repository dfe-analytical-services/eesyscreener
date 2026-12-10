# Check that filter groups are filters

Throw warning if filter groups are not included in the col_name column.

## Usage

``` r
check_api_filter_group_is_row(meta, verbose = FALSE, stop_on_error = FALSE)
```

## Arguments

- meta:

  A data frame of the metadata file

- verbose:

  logical, if TRUE prints feedback messages to console for every test,
  if FALSE run silently

- stop_on_error:

  logical, if TRUE will stop with an error if the result is "FAIL", and
  will throw genuine warning if result is "WARNING"

## Value

a single row data frame

## See also

Other check_api:
[`check_api_char_col_label()`](https://dfe-analytical-services.github.io/eesyscreener/reference/check_api_char_col_label.md),
[`check_api_char_col_name()`](https://dfe-analytical-services.github.io/eesyscreener/reference/check_api_char_col_name.md),
[`check_api_char_filter_items()`](https://dfe-analytical-services.github.io/eesyscreener/reference/check_api_char_filter_items.md),
[`check_api_char_loc_code()`](https://dfe-analytical-services.github.io/eesyscreener/reference/check_api_char_loc_code.md)

## Examples

``` r
check_api_filter_group_is_row(example_meta)
#>                     check result                             message
#> 1 api_filter_group_is_row   PASS There are no filter groups present.
#>   guidance_url duration
#> 1           NA       NA
check_api_filter_group_is_row(example_meta, verbose = TRUE)
#> ✔ There are no filter groups present.
#>                     check result                             message
#> 1 api_filter_group_is_row   PASS There are no filter groups present.
#>   guidance_url duration
#> 1           NA       NA
```
