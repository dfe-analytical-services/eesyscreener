#' Check for duplicate rows in data
#'
#' Anyone else picturing a cartoon Army general nicknamed 'Dupes'? Just me?
#' Nevermind, read on anyway...
#'
#' Checks for duplicate rows across observational unit and filter columns.
#' School, Provider, Institution, Campus, and Planning area rows are handled
#' specially: when data contains exclusively School or Provider rows, only
#' Institution and Planning area rows are excluded before checking. Campus rows
#' sit alongside their parent's rows, so files with only School, Provider or
#' Institution rows and their Campus rows are also checked. In all other cases,
#' School, Provider, Institution, Campus, and Planning area rows are all
#' excluded from the duplicate check.
#'
#' This check is intended to catch cases where there are multiple observation
#' values for any option that users would be able to select in the table on
#' EES. If this were to happen there's no guarantee what the users would see
#' and the data would be compromised. On top of this, this check will also
#' catch any full duplicate rows at the same time.
#'
#' To help with debugging, the check can optionally return the rows that are
#' duplicated across the observational unit and filter columns. This way users
#' can see which rows are duplicated to help with debugging their code. Many
#' an adamant analyst has challenged this code and said it was wrong before,
#' however, every single time the code has been proven right. General dupes
#' never lies!
#'
#' @inheritParams precheck_col_to_rows
#' @param return_dupes logical, if TRUE returns a data frame of the rows that
#'   are duplicated (across observational unit and filter columns) instead of
#'   the standard check result. All columns from the original data are
#'   included. Rows at excluded geographic levels are not included. When there
#'   are no duplicates, an empty data frame with the same columns is returned.
#'   Defaults to FALSE.
#'
#' @inherit check_filename_spaces return
#'
#' @family check_general
#'
#' @examples
#' check_general_dupes(example_data, example_meta)
#' check_general_dupes(example_data, example_meta, return_dupes = TRUE)
#' @export
check_general_dupes <- function(
  data,
  meta,
  verbose = FALSE,
  stop_on_error = FALSE,
  return_dupes = FALSE
) {
  start_time <- Sys.time()
  test_name <- get_check_name()

  ob_units <- get_acceptable_ob_units()
  filters_and_groups <- get_filters(meta, include_filter_groups = TRUE)
  check_cols <- intersect(c(ob_units, filters_and_groups), names(data))

  levels_present <- data |>
    dplyr::distinct(.data$geographic_level) |>
    dplyr::pull("geographic_level")

  has_campus <- "Campus" %in% levels_present
  single_parent <- is_single_parent_file(levels_present)

  if (single_parent && !"Institution" %in% levels_present) {
    exclude_levels <- c("Institution", "Planning area")
    note <- paste0(
      "Note that Institution and Planning area rows were",
      " not included in this check."
    )
  } else if (single_parent) {
    exclude_levels <- "Planning area"
    note <- "Note that Planning area rows were not included in this check."
  } else {
    exclude_levels <- c(
      get_campus_parent_levels()$geographic_level,
      if (has_campus) "Campus",
      "Planning area"
    )
    note <- paste0(
      "Note that School, Provider, Institution, ",
      if (has_campus) "Campus, ",
      "and Planning area rows were not included in this check."
    )
  }

  filtered_data <- data |>
    dplyr::filter(!.data$geographic_level %in% exclude_levels) |>
    dplyr::select(dplyr::all_of(check_cols))

  # count() is used rather than nrow(), and distinct() is compared against the
  # total count rather than using count(across(everything())), to avoid
  # materialisation under duckplyr stingy mode.
  n_total <- filtered_data |>
    dplyr::count() |>
    dplyr::pull("n")

  n_distinct <- filtered_data |>
    dplyr::distinct() |>
    dplyr::count() |>
    dplyr::pull("n")

  n_dupe_rows <- n_total - n_distinct

  if (return_dupes) {
    full_filtered_data <- data |>
      dplyr::filter(!.data$geographic_level %in% exclude_levels)

    if (n_dupe_rows == 0) {
      return(as.data.frame(full_filtered_data[0, ]))
    }

    dupe_keys <- filtered_data |>
      dplyr::group_by(dplyr::across(dplyr::everything())) |>
      dplyr::filter(dplyr::n() > 1) |>
      dplyr::ungroup() |>
      dplyr::distinct()

    return(
      full_filtered_data |>
        dplyr::semi_join(dupe_keys, by = check_cols) |>
        dplyr::arrange(dplyr::across(dplyr::all_of(check_cols))) |>
        as.data.frame()
    )
  }

  if (n_dupe_rows == 0) {
    test_output(
      test_name,
      "PASS",
      paste0("There are no duplicate rows in the data file. ", note),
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
          "{cli::qty(n_dupe_rows)}There {?is/are} {n_dupe_rows}",
          " duplicate row{?s} in the data file."
        ),
        " ",
        note
      ),
      duration = Sys.time() - start_time,
      verbose = verbose,
      stop_on_error = stop_on_error
    )
  }
}
