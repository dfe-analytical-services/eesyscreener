#' Check that the parent of each Campus row has its own rows
#'
#' The parent row holds the total across all of the parent's campuses, so a
#' file with Campus rows must also contain rows at the parent's level. The
#' parent code and name on each Campus row must exactly match the code and name
#' on one of those rows.
#'
#' Passes if there are no Campus rows in the data. Campus rows with an
#' incomplete parent are ignored here, as they are caught by
#' [check_geog_campus_parent()].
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
#' check_geog_campus_parent_rows(example_data)
#' check_geog_campus_parent_rows(example_data, verbose = TRUE)
#' @export
check_geog_campus_parent_rows <- function(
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
  problems <- character(0)

  for (i in seq_len(nrow(parent_levels))) {
    level <- parent_levels$geographic_level[i]
    code_col <- parent_levels$code_field[i]
    name_col <- parent_levels$name_field[i]

    is_complete <- !is.na(combos[[code_col]]) & !is.na(combos[[name_col]])
    if (!any(is_complete)) {
      next
    }

    campus_parents <- unique(data.frame(
      code = combos[[code_col]][is_complete],
      name = combos[[name_col]][is_complete]
    ))

    parent_rows <- data |>
      dplyr::filter(.data$geographic_level == !!level) |>
      dplyr::distinct(!!rlang::sym(code_col), !!rlang::sym(name_col)) |>
      dplyr::collect()

    if (nrow(parent_rows) == 0) {
      problems <- c(
        problems,
        paste0(
          "There are Campus rows with a parent ",
          level,
          ", but no ",
          level,
          " rows in the file. Add a row at ",
          level,
          " level for each parent, holding the total across all its campuses."
        )
      )
      next
    }

    # Match on both columns, as joining them into one string could make two
    # different pairs look the same
    unmatched_rows <- campus_parents |>
      dplyr::anti_join(
        data.frame(
          code = as.character(parent_rows[[code_col]]),
          name = as.character(parent_rows[[name_col]])
        ),
        by = c("code", "name")
      )
    unmatched <- paste0(unmatched_rows$code, " - ", unmatched_rows$name)

    if (nrow(unmatched_rows) > 0) {
      problems <- c(
        problems,
        paste0(
          cli::pluralize(
            "The following {cli::qty(length(unmatched))}parent{?s} of Campus ",
            "rows {?does/do} not match any "
          ),
          level,
          " row in the file: ",
          format_message_values(sort(unmatched)),
          ". The ",
          code_col,
          " and ",
          name_col,
          " on each Campus row must exactly match a ",
          level,
          " row."
        )
      )
    }
  }

  if (length(problems) == 0) {
    test_output(
      test_name,
      "PASS",
      "All parents of Campus rows have matching rows in the file.",
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  } else {
    test_output(
      test_name,
      "FAIL",
      paste0(problems, collapse = " "),
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  }
}
