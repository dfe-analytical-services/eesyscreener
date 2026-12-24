#' Check that campus codes are in the expected format
#'
#' Every `campus_code` on a Campus row must be one letter followed by 7 digits,
#' for example 'M0781701'. Any letter is accepted.
#'
#' Blank campus codes are ignored here, as they are caught by
#' [check_geog_level_completed()]. Passes if there are no Campus rows in the
#' data.
#'
#' @inheritParams check_col_names_spaces
#' @param combos Campus and parent combinations computed from the data. Used by
#'   [screen_dfs()] to share a single query across the Campus checks.
#'
#' @inherit check_filename_spaces return
#'
#' @family check_geog
#'
#' @examples
#' check_geog_campus_code(example_data)
#' check_geog_campus_code(example_data, verbose = TRUE)
#' @export
check_geog_campus_code <- function(
  data,
  verbose = FALSE,
  stop_on_error = FALSE,
  combos = get_campus_combos(data)
) {
  start_time <- Sys.time()
  test_name <- get_check_name()

  if (nrow(combos) == 0) {
    return(no_campus_result(test_name, start_time, verbose, stop_on_error))
  }

  codes <- sort(unique(remove_nas_blanks(combos$campus_code)))
  # \z rather than $, as $ also matches before a trailing newline
  invalid_codes <- codes[!grepl("^[A-Za-z][0-9]{7}\\z", codes, perl = TRUE)]

  if (length(invalid_codes) == 0) {
    test_output(
      test_name,
      "PASS",
      "All campus codes are in the expected format.",
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  } else {
    test_output(
      test_name,
      "FAIL",
      paste0(
        cli::pluralize(
          "The following campus_code {cli::qty(length(invalid_codes))}",
          "value{?s} {?is/are} not in the expected format: "
        ),
        format_message_values(invalid_codes),
        ". Campus codes must be one letter followed by 7 digits, for example ",
        "'M0781701'."
      ),
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  }
}
