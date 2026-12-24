#' Check that Campus rows have a parent School, Provider or Institution
#'
#' A Campus must have a parent School, Provider or Institution. EES links each
#' Campus row to its parent using the parent's columns, so every Campus row
#' must have both the code and the name completed for its parent:
#' `school_urn` and `school_name`, `provider_ukprn` and `provider_name`, or
#' `institution_id` and `institution_name`.
#'
#' Passes if there are no Campus rows in the data.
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
#' check_geog_campus_parent(example_data)
#' check_geog_campus_parent(example_data, verbose = TRUE)
#' @export
check_geog_campus_parent <- function(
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

  parent_levels <- get_campus_parent_levels()

  has_parent <- rep(FALSE, nrow(combos))
  for (i in seq_len(nrow(parent_levels))) {
    has_code <- !is.na(combos[[parent_levels$code_field[i]]])
    has_name <- !is.na(combos[[parent_levels$name_field[i]]])
    has_parent <- has_parent | (has_code & has_name)
  }

  orphan_count <- sum(combos$n[!has_parent])

  if (orphan_count == 0) {
    test_output(
      test_name,
      "PASS",
      "All Campus rows have a parent School, Provider or Institution.",
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  } else {
    test_output(
      test_name,
      "FAIL",
      cli::pluralize(
        "{orphan_count} Campus row{?s} {?does/do} not have both the code and ",
        "name of a parent School, Provider or Institution. Every Campus row ",
        "must have one of these pairs of columns completed: ",
        "'school_urn' and 'school_name', ",
        "'provider_ukprn' and 'provider_name', or ",
        "'institution_id' and 'institution_name'."
      ),
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  }
}
