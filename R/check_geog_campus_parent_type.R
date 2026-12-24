#' Check that Campus rows only use one type of parent
#'
#' All Campus rows in a file must have the same type of parent: School,
#' Provider or Institution. A parent type counts as used if its code or name
#' column is completed on any Campus row.
#'
#' Passes if there are no Campus rows in the data. Campus rows without a parent
#' are caught by [check_geog_campus_parent()].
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
#' check_geog_campus_parent_type(example_data)
#' check_geog_campus_parent_type(example_data, verbose = TRUE)
#' @export
check_geog_campus_parent_type <- function(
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

  is_used <- vapply(
    seq_len(nrow(parent_levels)),
    function(i) {
      any(
        !is.na(combos[[parent_levels$code_field[i]]]) |
          !is.na(combos[[parent_levels$name_field[i]]])
      )
    },
    logical(1)
  )
  used_levels <- parent_levels$geographic_level[is_used]

  if (length(used_levels) <= 1) {
    test_output(
      test_name,
      "PASS",
      "Campus rows do not use more than one type of parent.",
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  } else {
    test_output(
      test_name,
      "FAIL",
      paste0(
        "Campus rows have more than one type of parent completed: ",
        format_message_values(used_levels),
        ". All Campus rows in a file must have the same type of parent, with ",
        "the columns for other parent types left blank."
      ),
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  }
}
