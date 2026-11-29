# Basic import ------------------------------------------------------------

test_that("read_dta imports a Stata file", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  x <- tibble::tibble(
    id = 1:3,
    country = c("HU", "DE", "FR")
  )

  haven::write_dta(x, file)

  result <- read_dta(file)

  expect_true(is.survey(result))
  expect_equal(nrow(result), 3L)
  expect_equal(as.numeric(result$id), 1:3)
  expect_equal(as.character(result$country), x$country)
})


test_that("read_dta preserves observations and variable order", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    age = c(25, 35, 45),
    response = haven::labelled(
      c(1, 2, 1),
      labels = c(Yes = 1, No = 2)
    ),
    income = c(1000, 2000, 3000)
  )

  haven::write_dta(x, file)

  result <- read_dta(file, id = "test_survey")

  expect_true(is.survey(result))
  expect_equal(nrow(result), 3L)

  expect_equal(
    names(result),
    c("rowid", "age", "response", "income")
  )

  expect_equal(as.numeric(result$age), x$age)
  expect_equal(as.numeric(result$income), x$income)

  expect_equal(
    vctrs::vec_data(result$response),
    c(1, 2, 1)
  )
})


test_that("read_dta imports surveys without labelled variables", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    age = c(25, 35),
    income = c(1000, 2000)
  )

  haven::write_dta(x, file)

  result <- read_dta(file)

  expect_true(is.survey(result))
  expect_equal(nrow(result), 2L)
  expect_equal(ncol(result), 3L)
})


# Observation identifiers -------------------------------------------------

test_that("read_dta creates survey-specific observation IDs", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  haven::write_dta(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_dta(file, id = "test_survey")

  expect_equal(names(result)[1], "rowid")

  expect_equal(
    as.character(result$rowid),
    c("test_survey_1", "test_survey_2", "test_survey_3")
  )

  expect_false(anyDuplicated(result$rowid) > 0L)
})


test_that("read_dta preserves the generated rowid label", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  haven::write_dta(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_dta(file, id = "test_survey")

  expect_equal(
    labelled::var_label(result$rowid),
    "Unique identifier in test_survey"
  )
})


# Variable and value labels -----------------------------------------------

test_that("read_dta preserves value labels", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    response = haven::labelled(
      c(1, 2, 1),
      labels = c(Yes = 1, No = 2)
    )
  )

  haven::write_dta(x, file)

  result <- read_dta(file)

  expect_true(
    is.labelled_spss_survey(result$response)
  )

  expect_equal(
    labelled::val_labels(result$response),
    c(Yes = 1, No = 2)
  )

  expect_equal(
    vctrs::vec_data(result$response),
    c(1, 2, 1)
  )
})


test_that("read_dta preserves variable labels", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    age = c(25, 35, 45),
    response = haven::labelled(
      c(1, 2, 1),
      labels = c(Yes = 1, No = 2)
    )
  )

  labelled::var_label(x$age) <- "Age in years"
  labelled::var_label(x$response) <- "Survey response"

  haven::write_dta(x, file)

  result <- read_dta(file)

  expect_equal(
    labelled::var_label(result$age),
    "Age in years"
  )

  expect_equal(
    labelled::var_label(result$response),
    "Survey response"
  )
})


test_that("read_dta preserves Stata format metadata", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  haven::write_dta(
    data.frame(age = c(25, 35, 45)),
    file
  )

  original <- haven::read_dta(file)
  result <- read_dta(file)

  expect_equal(
    attr(result$age, "format.stata", exact = TRUE),
    attr(original$age, "format.stata", exact = TRUE)
  )
})


# Missing values ----------------------------------------------------------

test_that("read_dta preserves ordinary missing values", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  haven::write_dta(
    data.frame(age = c(25, NA_real_, 45)),
    file
  )

  result <- read_dta(file)

  expect_equal(
    as.numeric(result$age),
    c(25, NA_real_, 45)
  )

  expect_equal(sum(is.na(result$age)), 1L)
})


# Survey metadata and provenance ------------------------------------------

test_that("read_dta derives the default survey identifier", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  haven::write_dta(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_dta(file)

  expect_equal(
    attr(result, "id", exact = TRUE),
    fs::path_ext_remove(basename(file))
  )

  expect_equal(
    attr(result, "filename", exact = TRUE),
    basename(file)
  )
})


test_that("read_dta preserves explicit survey metadata", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  haven::write_dta(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_dta(
    file,
    id = "custom_survey",
    doi = "10.4232/example"
  )

  expect_equal(
    attr(result, "id", exact = TRUE),
    "custom_survey"
  )

  expect_equal(
    attr(result, "doi", exact = TRUE),
    "10.4232/example"
  )

  expect_equal(
    attr(result, "filename", exact = TRUE),
    basename(file)
  )
})


test_that("read_dta records provenance attributes", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  haven::write_dta(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_dta(file)

  object_size <- attr(result, "object_size", exact = TRUE)
  source_size <- attr(result, "source_file_size", exact = TRUE)

  expect_type(object_size, "double")
  expect_true(object_size > 0)

  expect_equal(
    source_size,
    file.info(file)$size
  )
})


# Error handling ----------------------------------------------------------

test_that("read_dta returns an empty survey for unreadable files", {
  file <- tempfile(fileext = ".dta")
  on.exit(unlink(file), add = TRUE)

  writeLines("Not a valid Stata file", file)

  expect_warning(
    result <- read_dta(file),
    "Returning an empty survey"
  )

  expect_true(is.survey(result))
  expect_equal(nrow(result), 0L)
  expect_equal(ncol(result), 0L)
})


test_that("read_dta rejects nonexistent files", {
  file <- tempfile(fileext = ".dta")

  expect_error(
    read_dta(file),
    "is not a file"
  )
})
