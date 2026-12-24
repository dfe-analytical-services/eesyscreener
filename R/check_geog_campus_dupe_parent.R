#' Check that each campus only has one parent
#'
#' The same `campus_code` must not appear under two different parents in one
#' file. Parents are compared using their code column: `school_urn`,
#' `provider_ukprn` or `institution_id`.
#'
#' Blank campus and parent codes are ignored here, as they are caught by
#' [check_geog_level_completed()] and [check_geog_campus_parent()]. Passes if
#' there are no Campus rows in the data.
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
#' check_geog_campus_dupe_parent(example_data)
#' check_geog_campus_dupe_parent(example_data, verbose = TRUE)
#' @export
check_geog_campus_dupe_parent <- function(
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

  # One row per distinct campus code and parent code. The parent column is kept
  # so that the same code used by two parent types counts as two parents.
  campus_parents <- lapply(
    get_campus_parent_levels()$code_field,
    function(code_col) {
      is_complete <- !is.na(combos$campus_code) & !is.na(combos[[code_col]])
      data.frame(
        campus_code = combos$campus_code[is_complete],
        parent_col = rep(code_col, sum(is_complete)),
        parent_code = combos[[code_col]][is_complete]
      )
    }
  )
  campus_parents <- unique(do.call(rbind, campus_parents))

  dupe_codes <- sort(unique(
    campus_parents$campus_code[duplicated(campus_parents$campus_code)]
  ))

  if (length(dupe_codes) == 0) {
    test_output(
      test_name,
      "PASS",
      "No campus codes appear under more than one parent.",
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
          "The following campus_code {cli::qty(length(dupe_codes))}",
          "value{?s} {?appears/appear} under more than one parent: "
        ),
        format_message_values(dupe_codes),
        ". Each campus must belong to only one School, Provider or ",
        "Institution."
      ),
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  }
}
