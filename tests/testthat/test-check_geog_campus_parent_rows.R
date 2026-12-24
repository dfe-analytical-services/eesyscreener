school_and_campus <- data.frame(
  geographic_level = c("School", "School", "Campus", "Campus"),
  school_urn = c("100000", "100001", "100000", "100001"),
  school_name = c("Test School", "Other School", "Test School", "Other School"),
  campus_code = c(NA, NA, "C0000001", "C0000002"),
  campus_name = c(NA, NA, "North campus", "South campus")
)

test_that("passes when there are no Campus rows", {
  result <- check_geog_campus_parent_rows(example_data)
  expect_equal(result$result, "PASS")
  expect_match(result$message, "no Campus level data")
})

test_that("passes when every parent has a matching row", {
  expect_equal(
    check_geog_campus_parent_rows(school_and_campus)$result,
    "PASS"
  )
})

test_that("passes for Provider and Institution parents", {
  provider <- school_and_campus |>
    dplyr::rename(provider_ukprn = "school_urn", provider_name = "school_name")
  provider$geographic_level <- c("Provider", "Provider", "Campus", "Campus")
  expect_equal(check_geog_campus_parent_rows(provider)$result, "PASS")

  institution <- school_and_campus |>
    dplyr::rename(
      institution_id = "school_urn",
      institution_name = "school_name"
    )
  institution$geographic_level <- rep(c("Institution", "Campus"), each = 2)
  expect_equal(check_geog_campus_parent_rows(institution)$result, "PASS")
})

test_that("fails when there are no rows at the parent level", {
  data <- school_and_campus[3:4, ]
  result <- check_geog_campus_parent_rows(data)
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "no School rows in the file")
  expect_error(check_geog_campus_parent_rows(data, stop_on_error = TRUE))
})

test_that("fails when one parent has no matching row (singular)", {
  result <- check_geog_campus_parent_rows(school_and_campus[-2, ])
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "parent of Campus rows does not match")
  expect_match(result$message, "'100001 - Other School'", fixed = TRUE)
  expect_no_match(result$message, "Test School")
})

test_that("fails when names do not exactly match (plural)", {
  data <- school_and_campus
  data$school_name[3:4] <- c("test school", "Other School ")
  result <- check_geog_campus_parent_rows(data)
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "parents of Campus rows do not match")
  expect_match(result$message, "'100000 - test school'", fixed = TRUE)
  expect_match(result$message, "'100001 - Other School '", fixed = TRUE)
})

test_that("fails when the code and name match different parent rows", {
  data <- school_and_campus
  data$school_name[3] <- "Other School"
  result <- check_geog_campus_parent_rows(data)
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "'100000 - Other School'", fixed = TRUE)
})

test_that("ignores Campus rows with an incomplete parent", {
  data <- school_and_campus
  data$school_name[4] <- NA
  expect_equal(check_geog_campus_parent_rows(data)$result, "PASS")
})

test_that("fails when different pairs look the same once joined together", {
  data <- data.frame(
    geographic_level = c("Institution", "Campus"),
    institution_id = c("A", "A - B"),
    institution_name = c("B - C", "C"),
    campus_code = c(NA, "C0000001"),
    campus_name = c(NA, "North campus")
  )
  expect_equal(check_geog_campus_parent_rows(data)$result, "FAIL")
})

test_that("is not affected by a data column called level", {
  data <- school_and_campus |>
    dplyr::mutate(level = "3")
  expect_equal(check_geog_campus_parent_rows(data)$result, "PASS")
})

test_that("matches numeric parent codes", {
  data <- school_and_campus |>
    dplyr::mutate(school_urn = as.integer(.data$school_urn))
  expect_equal(check_geog_campus_parent_rows(data)$result, "PASS")
})
