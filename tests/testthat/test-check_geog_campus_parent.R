school_and_campus <- data.frame(
  geographic_level = c("School", "Campus", "Campus"),
  school_urn = c("100000", "100000", "100000"),
  school_name = c("Test School", "Test School", "Test School"),
  campus_code = c(NA, "C0000001", "C0000002"),
  campus_name = c(NA, "North campus", "South campus")
)

test_that("passes when there are no Campus rows", {
  result <- check_geog_campus_parent(example_data)
  expect_equal(result$result, "PASS")
  expect_match(result$message, "no Campus level data")
})

test_that("passes when every Campus row has a parent code and name", {
  result <- check_geog_campus_parent(school_and_campus)
  expect_equal(result$result, "PASS")
  expect_no_error(
    check_geog_campus_parent(school_and_campus, stop_on_error = TRUE)
  )
})

test_that("passes when Campus rows use different parent columns", {
  data <- data.frame(
    geographic_level = c("Campus", "Campus", "Campus"),
    school_urn = c("100000", NA, ""),
    school_name = c("Test School", NA, ""),
    provider_ukprn = c(NA, "10000001", NA),
    provider_name = c(NA, "Test Provider", NA),
    institution_id = c(NA, NA, "INST1"),
    institution_name = c(NA, NA, "Test Institution"),
    campus_code = c("C0000001", "C0000002", "C0000003"),
    campus_name = c("A", "B", "C")
  )
  expect_equal(check_geog_campus_parent(data)$result, "PASS")
})

test_that("fails when no parent columns are in the data file", {
  data <- data.frame(
    geographic_level = "Campus",
    campus_code = "C0000001",
    campus_name = "North campus"
  )
  result <- check_geog_campus_parent(data)
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "'school_urn' and 'school_name'")
  expect_match(result$message, "'provider_ukprn' and 'provider_name'")
  expect_match(result$message, "'institution_id' and 'institution_name'")
  expect_error(check_geog_campus_parent(data, stop_on_error = TRUE))
})

test_that("fails when one Campus row has no parent code (singular)", {
  data <- school_and_campus |>
    dplyr::mutate(school_urn = c("100000", NA, "100000"))
  result <- check_geog_campus_parent(data)
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "^1 Campus row does not have both")
})

test_that("fails when Campus rows have no parent name (plural)", {
  data <- school_and_campus |>
    dplyr::mutate(school_name = c("Test School", "", NA))
  result <- check_geog_campus_parent(data)
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "^2 Campus rows do not have both")
})

test_that("treats whitespace as blank", {
  data <- school_and_campus |>
    dplyr::mutate(school_urn = c("100000", " ", "100000"))
  expect_equal(check_geog_campus_parent(data)$result, "FAIL")
})

test_that("fails when the code and name are for different parent types", {
  data <- data.frame(
    geographic_level = "Campus",
    school_urn = "100000",
    school_name = NA,
    provider_ukprn = NA,
    provider_name = "Test Provider",
    campus_code = "C0000001",
    campus_name = "North campus"
  )
  expect_equal(check_geog_campus_parent(data)$result, "FAIL")
})

test_that("counts every row when Campus rows are repeated", {
  data <- school_and_campus |>
    dplyr::mutate(school_urn = NA)
  result <- check_geog_campus_parent(rbind(data, data))
  expect_match(result$message, "^4 Campus rows")
})

test_that("ignores blank parent columns on non-Campus rows", {
  data <- dplyr::bind_rows(
    school_and_campus,
    data.frame(geographic_level = "National", school_urn = NA)
  )
  expect_equal(check_geog_campus_parent(data)$result, "PASS")
})

test_that("handles numeric parent codes in DuckDB data", {
  data <- school_and_campus |>
    dplyr::mutate(school_urn = c(100000L, 100000L, NA)) |>
    duckplyr::as_duckdb_tibble()

  on.exit(suppressMessages(duckplyr::methods_restore()), add = TRUE)
  suppressMessages(duckplyr::methods_overwrite())

  result <- check_geog_campus_parent(data)
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "^1 Campus row does not have both")
})
