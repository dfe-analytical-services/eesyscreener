campus_data <- function(codes) {
  data.frame(
    geographic_level = "Campus",
    campus_code = codes,
    campus_name = "Test campus"
  )
}

test_that("passes when there are no Campus rows", {
  result <- check_geog_campus_code(example_data)
  expect_equal(result$result, "PASS")
  expect_match(result$message, "no Campus level data")
})

test_that("passes for one letter followed by 7 digits", {
  data <- campus_data(
    c("M0781701", "C0781702", "D0781703", "S0781700", "Z0781704")
  )
  expect_equal(check_geog_campus_code(data)$result, "PASS")
})

test_that("fails for one invalid code (singular)", {
  data <- campus_data(c("M0781701", "0781702"))
  result <- check_geog_campus_code(data)
  expect_equal(result$result, "FAIL")
  expect_match(
    result$message,
    "campus_code value is not in the expected format: '0781702'",
    fixed = TRUE
  )
  expect_match(result$message, "one letter followed by 7 digits")
  expect_error(check_geog_campus_code(data, stop_on_error = TRUE))
})

test_that("fails for each type of invalid code (plural)", {
  invalid_codes <- c(
    "M078170",
    "M07817011",
    "MC781701",
    "07817010",
    "M078170A",
    "M0781701 ",
    "M0781701\n",
    " ",
    "x"
  )
  result <- check_geog_campus_code(campus_data(invalid_codes))
  expect_equal(result$result, "FAIL")
  expect_match(result$message, "values are not in the expected format")
  for (code in invalid_codes) {
    expect_match(result$message, paste0("'", code, "'"), fixed = TRUE)
  }
})

test_that("limits how many invalid codes are listed", {
  result <- check_geog_campus_code(campus_data(paste0("bad", 10:21)))
  expect_match(result$message, "'bad19' and 2 more", fixed = TRUE)
  expect_no_match(result$message, "bad20")
})

test_that("ignores blank codes and codes on other levels", {
  data <- rbind(
    campus_data(c("M0781701", NA, "")),
    data.frame(
      geographic_level = "School",
      campus_code = "bad",
      campus_name = NA
    )
  )
  expect_equal(check_geog_campus_code(data)$result, "PASS")
})
