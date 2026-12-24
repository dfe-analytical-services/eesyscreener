two_schools <- data.frame(
  geographic_level = c("Campus", "Campus", "Campus", "Campus"),
  school_urn = c("100000", "100000", "100001", "100001"),
  school_name = c("Test School", "Test School", "Other School", "Other School"),
  campus_code = c("C0000001", "C0000002", "C0000003", "C0000004"),
  campus_name = c("A", "B", "C", "D")
)

test_that("passes when there are no Campus rows", {
  result <- check_geog_campus_dupe_parent(example_data)
  expect_equal(result$result, "PASS")
  expect_match(result$message, "no Campus level data")
})

test_that("passes when a campus is repeated under the same parent", {
  expect_equal(
    check_geog_campus_dupe_parent(rbind(two_schools, two_schools))$result,
    "PASS"
  )
})

test_that("fails when one campus has two parents (singular)", {
  data <- two_schools
  data$campus_code[3] <- "C0000001"
  result <- check_geog_campus_dupe_parent(data)
  expect_equal(result$result, "FAIL")
  expect_match(
    result$message,
    "value appears under more than one parent: 'C0000001'",
    fixed = TRUE
  )
  expect_error(check_geog_campus_dupe_parent(data, stop_on_error = TRUE))
})

test_that("fails when several campuses have two parents (plural)", {
  data <- two_schools
  data$campus_code[3:4] <- c("C0000001", "C0000002")
  result <- check_geog_campus_dupe_parent(data)
  expect_equal(result$result, "FAIL")
  expect_match(
    result$message,
    "values appear under more than one parent: 'C0000001', 'C0000002'",
    fixed = TRUE
  )
})

test_that("fails when a campus has parents of different types", {
  data <- data.frame(
    geographic_level = c("Campus", "Campus"),
    school_urn = c("1", NA),
    institution_id = c(NA, "1"),
    campus_code = "C0000001",
    campus_name = "North campus"
  )
  expect_equal(check_geog_campus_dupe_parent(data)$result, "FAIL")
})

test_that("ignores blank campus and parent codes", {
  data <- two_schools
  data$campus_code[c(1, 3)] <- c(NA, "")
  data <- rbind(data, data[2, ])
  data$school_urn[5] <- NA
  expect_equal(check_geog_campus_dupe_parent(data)$result, "PASS")
})
