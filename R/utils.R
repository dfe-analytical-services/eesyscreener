#' Get the check name from the calling function
#'
#' Derives the check name by getting the name of the function that called this
#' helper, and stripping the `check_` or `precheck_` prefix. This keeps the
#' check name in `test_output()` automatically in sync with the function name.
#'
#' Walks up the call stack to find the nearest `check_` or `precheck_` function,
#' so it works whether called directly or passed through helpers like
#' `test_output()`.
#'
#' @keywords internal
#' @noRd
#' @returns A single character string with the check name
get_check_name <- function() {
  for (i in seq_len(sys.nframe() - 1)) {
    call <- sys.call(-i)
    fn_name <- as.character(call[[1]])
    if (grepl("^(check|precheck)_", fn_name)) {
      return(sub("^(check|precheck)_", "", fn_name))
    }
  }
  stop(
    paste0(
      "get_check_name() must be called from within a check_ or precheck_",
      " function."
    )
  )
}

#' Handle null filenames
#'
#' Helper function to handle null filenames and return a string for the
#' message.
#'
#' @param string filename in to be transformed
#' @keywords internal
#' @noRd
#' @returns string
null_filename <- function(string = NULL) {
  ifelse(is.null(string), "the tested data frame", paste0("'", string, "'"))
}

#' Create test output
#'
#' Helper function to handle the output from an individual test, gives us an
#' easier way to make changes in the future if we want to change the output
#' format.
#'
#' Made available to users for documentation purposes to illustrate the output
#' format of the checks.
#'
#' @param test_name name of the test being run
#' @param result result of the test being run
#' @param message message to be returned
#' @param guidance_url optional url for more information
#' @param verbose logical, if TRUE prints feedback messages to console for
#' every test, if FALSE run silently
#' @param stop_on_error logical, if TRUE will stop with an error if the result
#' is "FAIL", and will throw genuine warning if result is "WARNING"
#'
#' @keywords internal
#' @noRd
#'
#' @returns a single row data frame
test_output <- function(
  test_name,
  result,
  message,
  guidance_url = NA,
  verbose,
  stop_on_error,
  duration = NA
) {
  show_message <- (verbose) || (stop_on_error && result != "PASS")

  if (show_message) {
    if (result == "PASS") {
      cli::cli_alert_success(message)
    } else if (result == "WARNING") {
      if (stop_on_error) {
        cli::cli_warn(message)
      } else {
        cli::cli_alert_warning(message)
      }
    } else if (result == "FAIL") {
      if (stop_on_error) {
        cli::cli_abort(message)
      } else {
        cli::cli_alert_danger(message)
      }
    }
  }

  data.frame(
    "check" = test_name,
    "result" = result,
    "message" = message,
    "guidance_url" = guidance_url,
    "duration" = duration,
    row.names = NULL
  )
}

#' Validate filenames in function arguments
#'
#' Helper function to validate filename arguments are correct format
#'
#' @param datafilename data file filename
#' @param metafilename metadata file filename
#' @keywords internal
#' @noRd
#' @returns silently, error if filename is incorrectly supplied
validate_arg_filenames <- function(datafilename, metafilename) {
  if (!is.character(datafilename) || length(datafilename) != 1) {
    cli::cli_abort("`datafilename` must be a single string.")
  }
  if (!is.character(metafilename) || length(metafilename) != 1) {
    cli::cli_abort("`metafilename` must be a single string.")
  }
}

#' Validate data frames in function arguments
#'
#' Helper function to validate data object arguments are correct format
#'
#' @param datafile datafile object
#' @param metafile metadata object
#' @keywords internal
#' @noRd
#' @returns silently, error if data object is incorrectly supplied
validate_arg_dfs <- function(datafile, metafile) {
  if (!is.data.frame(datafile)) {
    cli::cli_abort("`datafile` must be a data frame.")
  }
  if (!is.data.frame(metafile)) {
    cli::cli_abort("`metafile` must be a data frame.")
  }
}

#' Validate logical argument
#'
#' Helper function to validate logical argument is logical
#'
#' @param logical logical argument to validate
#' @keywords internal
#' @noRd
#' @returns silently, error if logical option is incorrectly supplied
validate_arg_logical <- function(logical, name) {
  if (!is.logical(logical) || length(logical) != 1) {
    cli::cli_abort(
      sprintf("`%s` must be a single logical value.", name)
    )
  }
}

#' Read in CSV files
#'
#' Helper for reading in CSV files in a standard way. Provides validation
#' that they are CSV (or gzipped CSV) files before reading.
#'
#' @param datapath Path to the data CSV (or gzipped CSV) file
#' @param metapath Path to the meta CSV (or gzipped CSV) file
#' @param use_duckdb logical, if TRUE will use duckdb for reading the files, if
#' FALSE will read the files fully into memory as data frames. Default is TRUE,
#' but for small files (under 5 MB) it will automatically switch to FALSE to
#' avoid duckdb overhead outweighing the benefits.
#' @return a duckplyr data frame named 'data' and a data table named
#' 'meta'
#' @examples
#' # Create temp files for the example
#' data_file <- tempfile(fileext = ".csv")
#' meta_file <- tempfile(fileext = ".meta.csv")
#' write.csv(example_data, data_file, row.names = FALSE)
#' write.csv(example_meta, meta_file, row.names = FALSE)
#'
#' files <- read_ees_files(data_file, meta_file)
#' files
#'
#' # Clean up temp files
#' file.remove(data_file)
#' file.remove(meta_file)
#' @keywords internal
#' @noRd
read_ees_files <- function(datapath, metapath, use_duckdb = TRUE) {
  # Check if files exist
  if (!file.exists(datapath)) {
    cli::cli_abort(sprintf("No file found at %s", datapath))
  }
  if (!file.exists(metapath)) {
    cli::cli_abort(sprintf("No file found at %s", metapath))
  }

  # Check if files are CSV files based on MIME type (if possible)
  # Use 'mime' package if available, otherwise fall back to extension check
  data_mime <- mime::guess_type(datapath)
  meta_mime <- mime::guess_type(metapath)
  if (
    !identical(data_mime, "text/csv") &&
      !identical(data_mime, "application/gzip")
  ) {
    cli::cli_abort(
      sprintf(
        paste0(
          "Data file at %s does not have a CSV or GZIP MIME type.",
          "\nMIME type found: %s"
        ),
        datapath,
        data_mime
      )
    )
  }
  if (
    !identical(meta_mime, "text/csv") &&
      !identical(data_mime, "application.gzip")
  ) {
    cli::cli_abort(
      sprintf(
        paste0(
          "Meta data file at %s does not have a CSV or GZIP",
          " MIME type.\nMIME type found: %s"
        ),
        metapath,
        meta_mime
      )
    )
  }

  # Read in the CSV files -----------------------------------------------------
  # Column count from header only — avoids a full DuckDB schema scan.
  n_data_cols <- length(
    scan(
      datapath,
      what = "",
      nlines = 1,
      sep = ",",
      quote = '"',
      quiet = TRUE
    )
  )

  if (use_duckdb) {
    # Large files: lazy DuckDB reading for performance.
    # Setting all columns to VARCHAR as everything can basically contain a
    # character (i.e. indicators often contain x, c, z, etc)
    datafile <- datapath |>
      duckplyr::read_csv_duckdb(
        options = list(
          types = list(rep("VARCHAR", n_data_cols)),
          quote = '"'
        )
      )
  } else {
    # Small files: use duckplyr reader then collect into memory.
    # Subsequent checks run via plain dplyr with no
    # per-query DuckDB overhead.
    datafile <- datapath |>
      duckplyr::read_csv_duckdb(
        options = list(
          types = list(rep("VARCHAR", n_data_cols)),
          quote = '"'
        )
      ) |>
      dplyr::collect()
  }

  # Issue with read.csv falling over when handed files from Azure, so using
  # duckplyr as a safer reading in method.
  # Metadata is always tiny so reading fully into memory.
  metafile <- duckplyr::read_csv_duckdb(metapath) |>
    dplyr::collect()

  list(data = datafile, meta = metafile)
}

#' Write out CSV files
#'
#' Helper for writing out CSV files in a standard way. Provides some standard
#' cleaning for writing
#' data frame contents to CSV to handle things like NAs.
#'
#' @param data Data to be written out
#' @param meta Meta to be written out
#' @param outdir Output path
#' @param stub String for the filename stub
#' @return List of the file paths
#' @examples
#' # Create temp files for the example
#' temp_dir <- tempdir()
#' write_ees_files(
#'   example_data, example_meta, outdir = temp_dir, stub = "example"
#' )
#'
#' # Clean up temp files
#' file.remove(path(temp_dir, paste0("example.csv")))
#' file.remove(path(temp_dir, paste0("example.meta.csv")))
#' @keywords internal
#' @noRd
write_ees_files <- function(data, meta, outdir, stub) {
  # Check if directory exist
  if (!dir.exists(outdir)) {
    cli::cli_abort(sprintf("No directory found at %s", outdir))
  }

  data_path <- file.path(outdir, paste0(stub, ".csv"))
  meta_path <- file.path(outdir, paste0(stub, ".meta.csv"))

  readr::write_csv(data, data_path)
  # Clean up any issues in the meta
  meta <- meta |>
    dplyr::mutate(
      dplyr::across(dplyr::everything(), as.character),
      dplyr::across(dplyr::everything(), ~ dplyr::if_else(is.na(.), "", .))
    )
  readr::write_csv(meta, meta_path)
  # Output the file paths
  list(
    data_path = data_path,
    meta_path = meta_path
  )
}

#' Get all column names referenced in metadata
#'
#' Get the names of all indicators, filters, and filter groups that are
#' referenced in the metadata.
#'
#' Assumes the col_name, and filter_grouping_column are present in the
#' metadata.
#'
#' @param meta data.frame of the metadata
#' @param grouping_cols logical, if TRUE will include filter grouping columns
#' @param excl_indicators logical, if TRUE will exclude indicators
#' @keywords internal
#' @noRd
#' @returns character vector of column names
get_cols_meta <- function(
  meta,
  grouping_cols = FALSE,
  excl_indicators = FALSE
) {
  if (excl_indicators) {
    meta <- meta[meta$col_type != "Indicator", ]
  }
  cols <- meta$col_name
  if (grouping_cols) {
    cols <- c(cols, meta$filter_grouping_column)
  }

  cols |>
    remove_nas_blanks() |>
    unique()
}

#' Get all acceptable observation unit columns
#'
#' Gets the names of all acceptable observation unit columns, including time and
#' geographic identifiers.
#'
#' @param meta data.frame of the metadata
#' @param grouping_cols logical, if TRUE will include filter grouping columns
#' @keywords internal
#' @noRd
#' @returns character vector of column names
get_acceptable_ob_units <- function() {
  geography_cols <- unlist(
    eesyscreener::geography_df[, c(
      "code_field",
      "name_field",
      "code_field_secondary"
    )],
    use.names = FALSE
  ) |>
    remove_nas_blanks()

  c(
    "time_period",
    "time_identifier",
    "geographic_level",
    geography_cols
  )
}

#' Get all geographic code columns
#'
#' Gets the names of all geographic code columns from the geography dataframe
#'
#' @keywords internal
#' @noRd
#' @returns character vector of column names
get_geo_code_cols <- function() {
  c(
    eesyscreener::geography_df$code_field,
    eesyscreener::geography_df$code_field_secondary
  ) |>
    remove_nas_blanks() |>
    unique()
}

#' Get all geographic name columns
#'
#' Gets the names of all geographic name columns from the geography dataframe
#'
#' @keywords internal
#' @noRd
#' @returns character vector of column names
get_geo_name_cols <- function() {
  eesyscreener::geography_df$name_field |>
    remove_nas_blanks() |>
    unique()
}

#' Get columns for a geographic level
#'
#' Gets the code, name, and secondary code column names for a given geographic
#' level from the geography dataframe.
#'
#' @param geographic_level character, the geographic level to filter to. Must
#' match a value in `geography_df$geographic_level`.
#' @keywords internal
#' @noRd
#' @returns character vector of column names
get_geog_level_cols <- function(geographic_level) {
  if (!geographic_level %in% eesyscreener::geography_df$geographic_level) {
    cli::cli_abort(
      c(
        "{.val {geographic_level}} is not a valid geographic level.",
        i = paste0(
          "Valid levels are: ",
          "{.val {eesyscreener::geography_df$geographic_level}}."
        )
      )
    )
  }
  level_row <- eesyscreener::geography_df[
    eesyscreener::geography_df$geographic_level == geographic_level,
  ]
  unlist(
    level_row[, c("code_field", "name_field", "code_field_secondary")],
    use.names = FALSE
  ) |>
    remove_nas_blanks()
}

#' Get all filter grouping columns
#'
#' Gets the names of all filter grouping columns from the metadata
#'
#' @keywords internal
#' @noRd
#' @returns character vector of column names
get_filter_groups <- function(meta) {
  meta$filter_grouping_column |>
    remove_nas_blanks()
}

#' Get all filter and filter grouping columns
#'
#' Gets the names of all filter and filter grouping columns from the metadata
#'
#' @param include_filter_groups logical, if TRUE will include filter grouping
#' columns, if FALSE will only return filter columns, defaults to FALSE
#' @keywords internal
#' @noRd
#' @returns character vector of column names
get_filters <- function(meta, include_filter_groups = FALSE) {
  filter_cols <- meta$col_name[meta$col_type == "Filter"]

  if (!include_filter_groups) {
    return(filter_cols)
  }

  c(filter_cols, get_filter_groups(meta))
}

#' Remove NAs and blank strings from a vector
#'
#' Can be used at the end of a pipe to remove both NA values and blank strings.
#'
#' This is generally used to filter out valid blank values to allow the checks
#' to only look at anything that wouldn't be read as blank by EES.
#'
#' @param vector A vector
#' @returns The input with NAs and blank strings removed
#' @keywords internal
#' @noRd
remove_nas_blanks <- function(vector) {
  if (is.null(vector)) {
    return(NULL)
  }
  if (is.vector(vector)) {
    vector[!is.na(vector) & vector != ""]
  } else {
    stop("Input must be a vector.")
  }
}

#' Write eesyscreener results to log file
#'
#' @param results list of resuts returned by eesyscreener checks
#' @param file_details list of file details to pass to the log. Can include
#' filename and filesize
#' @param data_details list of data details to pass to the log. Can include
#' ncols and nrows
#' @param completed parameter to declare tests finished, logical, default=FALSE
#' @inheritParams screen_dfs
#' @returns NULL
#' @keywords internal
#' @noRd
write_json_log <- function(
  results,
  log_key = NULL,
  log_dir = NULL,
  file_details = list(filename = NULL, filesize = NULL),
  data_details = list(nrows = NULL, ncols = NULL),
  completed = FALSE
) {
  if (!is.null(log_key) && !is.null(log_dir)) {
    log_file <- paste0("eesyscreener_log_", log_key, ".json")
    log_path <- file.path(log_dir, log_file)
    if (file.exists(log_path)) {
      log <- jsonlite::read_json(log_path, simplifyVector = TRUE)
      if (!is.null(log$results)) {
        log_results <- log$results
        # TODO: See if I can remove this relatively hacky workaround
        # to make tests pass
        if ("guidance_url" %in% names(log_results)) {
          log_results$guidance_url[log_results$guidance_url == "NA"] <- NA
        }
        results <- log_results |>
          rbind(results) |>
          dplyr::distinct()
      }
      log$progress <- nrow(results) / nrow(eesyscreener::example_output) * 100.
      log$log_time <- Sys.time()
      log$results <- results
      if (!is.null(file_details$filename)) {
        log$filename <- file_details$filename
      }
      if (!is.null(file_details$filesize)) {
        log$filesize <- file_details$filesize
      }
      if (!is.null(data_details$nrows)) {
        log$nrows <- data_details$nrows
      }
      if (!is.null(data_details$ncols)) {
        log$ncols <- data_details$ncols
      }
    } else {
      log <- list(
        progress = nrow(results) / nrow(eesyscreener::example_output) * 100.,
        status = "Initiating screening",
        filename = file_details$filename,
        filesize = file_details$filesize,
        nrows = data_details$nrows,
        ncols = data_details$ncols,
        start_time = Sys.time(),
        log_time = Sys.time(),
        completed = FALSE,
        results = results
      )
    }
    if (is.null(results)) {
      log$progress <- 0
    }
    # Set status params
    # run_and_log_check() currently sends an early return if any tests
    # fail, so the logging also reflects that in it's status updates.
    if (any(log$results[["result"]] == "FAIL")) {
      log$status <- "FAIL"
      log$completed <- TRUE
    } else if (log$progress == 100 | completed) {
      log$status <- "PASS"
      log$completed <- TRUE
    } else {
      log$status <- "Screening not yet completed"
      log$completed <- FALSE
    }
    jsonlite::write_json(
      log,
      log_path,
      pretty = TRUE,
      na = "string"
    )
  }
}

#' Render standard URL
#'
#' @param slug string to paste to base domain
#' @param domain base domain. Can be "analysts_guide", "ees", "dfe_github"
#' or "screener_app_repo"
#' @returns String containing URL
#' @keywords internal
#' @noRd
render_url <- function(slug, domain = "analysts_guide") {
  if (
    !domain %in% c("analysts_guide", "ees", "dfe_github", "screener_app_repo")
  ) {
    stop(
      paste0(
        "Please choose one of 'analysts_guide', 'ees', 'dfe_github' or",
        " 'screener_app_repo'"
      )
    )
  }
  url <- list(
    analysts_guide = paste0(
      "https://dfe-analytical-services.github.io/",
      "analysts-guide/"
    ),
    ees = "https://explore-education-statistics.service.gov.uk/",
    dfe_github = "https://github.com/dfe-analytical-services/",
    screener_app_repo = paste0(
      "https://raw.githubusercontent.com/dfe-analytical-services/",
      "dfe-published-data-qa/refs/heads/main/"
    )
  )
  paste0(
    url[domain],
    slug
  )
}

#' Run a check, log the results, and determine if early return is needed
#'
#' This is used in the screen_dfs function and appends new check results to
#' the existing results, updates (or creates) a JSON log, and checks if any
#' check has failed. If any result is "FAIL", it signals an early return is
#' needed.
#'
#' @param all_results A data frame containing all previous check results.
#' @param check_results A data frame with the results of the current check.
#' @param stage Character. The name of the current stage to annotate in the
#' results.
#' @param log_key Character. The key to use for logging.
#' @param log_dir Character. The directory where logs should be written.
#' @param data_details List. Additional details about the data to include in
#' the log.
#' @param completed flag to help denote final test in series
#'
#' @return A list with two elements: {all_results} (the updated results data
#' frame)
#'   and {early_return} (logical, TRUE if any result is "FAIL").
#'
#' @keywords internal
#' @noRd
run_and_log_check <- function(
  all_results,
  check_results,
  stage,
  log_key,
  log_dir,
  data_details,
  completed = FALSE
) {
  check_results[["stage"]] <- stage

  all_results <- rbind(all_results, check_results)

  write_json_log(
    check_results,
    log_key = log_key,
    log_dir = log_dir,
    data_details = data_details,
    completed = completed
  )

  if (any(all_results[["result"]] == "FAIL")) {
    return(list(all_results = all_results, early_return = TRUE))
  }
  list(all_results = all_results, early_return = FALSE)
}

#' Get the geographic levels that can be the parent of a Campus
#'
#' A Campus must have a parent School, Provider or Institution. This matches
#' the campus parent levels used by EES when importing data.
#'
#' @keywords internal
#' @noRd
#' @returns data.frame with a row per parent level, and columns
#' `geographic_level`, `code_field` and `name_field`
get_campus_parent_levels <- function() {
  parent_levels <- c("School", "Provider", "Institution")
  eesyscreener::geography_df[
    eesyscreener::geography_df$geographic_level %in% parent_levels,
    c("geographic_level", "code_field", "name_field")
  ]
}

# School and Provider can be imported alone. Institution requires Campus.
is_single_parent_file <- function(levels_present) {
  parents <- setdiff(levels_present, "Campus")
  length(parents) == 1 &&
    parents %in% get_campus_parent_levels()$geographic_level &&
    (parents != "Institution" || "Campus" %in% levels_present)
}

no_campus_result <- function(test_name, start_time, verbose, stop_on_error) {
  test_output(
    test_name,
    "PASS",
    "There is no Campus level data in the data file.",
    duration = Sys.time() - start_time,
    verbose = verbose,
    stop_on_error = stop_on_error
  )
}

#' Get the distinct campus and parent combinations from Campus rows
#'
#' Runs a single query and only collects the distinct combinations, so it is
#' safe to use on large lazy data. Blank strings are returned as NA, as are
#' whitespace-only strings in all columns except `campus_code`. Any campus or
#' parent column that isn't in the data is returned as all NA.
#'
#' @param data data.frame of the data file being screened
#' @keywords internal
#' @noRd
#' @returns data.frame of character columns, plus `n`, the number of rows in
#' the data for each combination. Has no rows if there are no Campus rows
get_campus_combos <- function(data) {
  parent_levels <- get_campus_parent_levels()
  cols <- c(
    get_geog_level_cols("Campus"),
    parent_levels$code_field,
    parent_levels$name_field
  )
  present_cols <- intersect(cols, dplyr::tbl_vars(data))

  combos <- data |>
    dplyr::filter(.data$geographic_level == "Campus") |>
    dplyr::count(!!!rlang::syms(present_cols)) |>
    dplyr::collect() |>
    as.data.frame()
  combos <- combos[combos$n > 0, , drop = FALSE]

  for (col in present_cols) {
    values <- as.character(combos[[col]])
    # Whitespace-only campus codes are kept so check_geog_campus_code() can
    # flag them, as check_geog_level_completed() doesn't treat them as blank
    is_blank <- if (col == "campus_code") {
      values %in% ""
    } else {
      trimws(values) %in% ""
    }
    values[is_blank] <- NA_character_
    combos[[col]] <- values
  }
  for (col in setdiff(cols, present_cols)) {
    combos[[col]] <- rep(NA_character_, nrow(combos))
  }

  combos
}

#' Format values for use in a check message
#'
#' Quotes and comma separates the values. Only the first `max_values` are
#' listed, to keep messages readable when a file has thousands of failures.
#'
#' @param values character vector of values
#' @param max_values maximum number of values to list
#' @keywords internal
#' @noRd
#' @returns single string
format_message_values <- function(values, max_values = 10) {
  formatted <- paste0(
    "'",
    paste0(utils::head(values, max_values), collapse = "', '"),
    "'"
  )
  extra <- length(values) - max_values
  if (extra > 0) {
    formatted <- paste0(formatted, " and ", extra, " more")
  }
  formatted
}
