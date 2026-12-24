test_that("Checks do not pull large data into memory", {
  # This test runs the checks in stingy mode, which refuses to run if a check
  # attempts to materialise the data.
  # More info here: https://duckplyr.tidyverse.org/articles/prudence.html
  # If a test really needs to break this test, then we'll need to do some
  # development on the EES infrastructure side of things to allow that to run
  # successfully.
  expect_no_error(
    screen_dfs(
      example_comma_data,
      example_comma_meta,
      prudence = "stingy",
      use_duckdb = TRUE
    )
  )
})

test_that("Campus checks do not pull large data into memory", {
  # The example data has no Campus rows, so the campus checks return early in
  # the test above.
  campus_data <- data.frame(
    geographic_level = c("School", "Campus"),
    school_urn = "130843",
    school_name = "Test college",
    campus_code = c(NA, "M0781701"),
    campus_name = c(NA, "Main site")
  ) |>
    duckplyr::as_duckdb_tibble(prudence = "stingy")

  on.exit(suppressMessages(duckplyr::methods_restore()), add = TRUE)
  suppressMessages(duckplyr::methods_overwrite())

  expect_equal(check_geog_level_completed(campus_data)$result, "PASS")
  blank_name <- campus_data |>
    dplyr::mutate(campus_name = "   ")
  expect_equal(check_geog_level_completed(blank_name)$result, "FAIL")

  expect_equal(check_geog_campus_code(campus_data)$result, "PASS")
  expect_equal(check_geog_campus_parent(campus_data)$result, "PASS")
  expect_equal(check_geog_campus_parent_type(campus_data)$result, "PASS")
  expect_equal(check_geog_campus_parent_rows(campus_data)$result, "PASS")
  expect_equal(check_geog_campus_dupe_parent(campus_data)$result, "PASS")
})
