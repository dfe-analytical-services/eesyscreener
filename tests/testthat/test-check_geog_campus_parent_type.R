mixed_parents <- data.frame(
  geographic_level = c("Campus", "Campus"),
  school_urn = c("100000", NA),
  school_name = c("Test School", NA),
  provider_ukprn = c(NA, "10000001"),
  provider_name = c(NA, "Test Provider"),
  campus_code = c("C0000001", "C0000002"),
  campus_name = c("North campus", "South campus")
)

test_that("passes when there are no Campus rows", {
  result <- check_geog_campus_parent_type(example_data)
  expect_equal(result$result, "PASS")
  expect_match(result$message, "no Campus level data")
})

test_that("passes when all Campus rows have the same type of parent", {
  data <- mixed_parents |>
    dplyr::mutate(
      school_urn = c("100000", "100001"),
      school_name = c("Test School", "Other School"),
      provider_ukprn = c(NA, ""),
      provider_name = c(NA, "")
    )
  expect_equal(check_geog_campus_parent_type(data)$result, "PASS")
})

test_that("fails when Campus rows have different types of parent", {
  result <- check_geog_campus_parent_type(mixed_parents)
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "'School', 'Provider'")
  expect_error(
    check_geog_campus_parent_type(mixed_parents, stop_on_error = TRUE)
  )
})

test_that("fails when one Campus row has two types of parent", {
  data <- mixed_parents[1, ] |>
    dplyr::mutate(provider_name = "Test Provider")
  expect_equal(check_geog_campus_parent_type(data)$result, "FAIL")
})

test_that("ignores parent columns on other levels", {
  data <- mixed_parents |>
    dplyr::mutate(geographic_level = c("Campus", "Provider"))
  expect_equal(check_geog_campus_parent_type(data)$result, "PASS")
})
