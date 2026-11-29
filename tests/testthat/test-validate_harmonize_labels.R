test_that("validate_harmonize_labels accepts valid lists", {
  mapping <- list(
    from = c("Yes", "No"),
    to = c("Agree", "Disagree"),
    numeric_values = c(1, 0)
  )

  expect_true(validate_harmonize_labels(mapping))
})


test_that("validate_harmonize_labels accepts data frames", {
  mapping <- data.frame(
    from = c("Yes", "No"),
    to = c("Agree", "Disagree"),
    numeric_values = c(1, 0)
  )

  expect_true(validate_harmonize_labels(mapping))
})


test_that("validate_harmonize_labels rejects invalid input types", {
  expect_error(
    validate_harmonize_labels("invalid"),
    "must be a list or data frame",
    fixed = TRUE
  )
})


test_that("validate_harmonize_labels identifies missing fields", {
  mapping <- list(
    from = c("Yes", "No"),
    to = c("Agree", "Disagree")
  )

  expect_error(
    validate_harmonize_labels(mapping),
    "Missing harmonization mapping fields: numeric_values",
    fixed = TRUE
  )
})


test_that("validate_harmonize_labels rejects non-character source labels", {
  mapping <- list(
    from = c(1, 2),
    to = c("Agree", "Disagree"),
    numeric_values = c(1, 0)
  )

  expect_error(
    validate_harmonize_labels(mapping),
    "'from' must be a character vector.",
    fixed = TRUE
  )
})


test_that("validate_harmonize_labels rejects non-character target labels", {
  mapping <- list(
    from = c("Yes", "No"),
    to = c(1, 2),
    numeric_values = c(1, 0)
  )

  expect_error(
    validate_harmonize_labels(mapping),
    "'to' must be a character vector.",
    fixed = TRUE
  )
})


test_that("validate_harmonize_labels rejects non-numeric target codes", {
  mapping <- list(
    from = c("Yes", "No"),
    to = c("Agree", "Disagree"),
    numeric_values = c("1", "0")
  )

  expect_error(
    validate_harmonize_labels(mapping),
    "'numeric_values' must be a numeric vector.",
    fixed = TRUE
  )
})


test_that("validate_harmonize_labels rejects unequal vector lengths", {
  mapping <- list(
    from = c("Yes", "No"),
    to = "Agree",
    numeric_values = c(1, 0)
  )

  expect_error(
    validate_harmonize_labels(mapping),
    "must be of equal lengths",
    fixed = TRUE
  )
})


test_that("validate_harmonize_labels accepts integer codes", {
  mapping <- list(
    from = c("Yes", "No"),
    to = c("Agree", "Disagree"),
    numeric_values = c(1L, 0L)
  )

  expect_true(validate_harmonize_labels(mapping))
})


test_that("validate_harmonize_labels accepts missing numeric codes", {
  mapping <- list(
    from = c("Yes", "Unknown"),
    to = c("Agree", "Missing"),
    numeric_values = c(1, NA_real_)
  )

  expect_true(validate_harmonize_labels(mapping))
})


test_that("validate_harmonize_labels accepts empty mappings", {
  mapping <- list(
    from = character(0),
    to = character(0),
    numeric_values = numeric(0)
  )

  expect_true(validate_harmonize_labels(mapping))
})
