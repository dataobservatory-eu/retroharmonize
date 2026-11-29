# Basic import ------------------------------------------------------------

test_that("read_spss imports the bundled example", {
  file <- system.file(
    "examples",
    "iris1.sav",
    package = "retroharmonize"
  )

  result <- read_spss(file, id = "my_iris")

  expect_true(is.survey(result))
  expect_s3_class(result, "survey_df")

  expect_equal(attr(result, "id"), "my_iris")
  expect_equal(attr(result, "filename"), "iris1.sav")
  expect_null(attr(result, "doi"))

  expect_true(
    all(
      c(
        "rowid",
        "Sepal.Length",
        "Sepal.Width",
        "Petal.Length",
        "Petal.Width",
        "Species"
      ) %in% names(result)
    )
  )
})


test_that("read_spss preserves observations and variable order", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    age = c(25, 35, 45),
    response = haven::labelled(
      c(1, 2, 1),
      labels = c(Yes = 1, No = 2)
    ),
    income = c(1000, 2000, 3000)
  )

  haven::write_sav(x, file)

  result <- read_spss(file, id = "test_survey")

  expect_true(is.survey(result))
  expect_equal(nrow(result), 3L)

  expect_equal(
    names(result)[1:4],
    c("rowid", "age", "response", "income")
  )

  expect_equal(as.numeric(result$age), x$age)
  expect_equal(as.numeric(result$income), x$income)

  expect_equal(
    vctrs::vec_data(result$response),
    c(1, 2, 1)
  )
})


test_that("read_spss imports surveys without labelled variables", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    age = c(25, 35),
    income = c(1000, 2000)
  )

  haven::write_sav(x, file)

  result <- read_spss(file)

  expect_true(is.survey(result))
  expect_equal(nrow(result), 2L)
  expect_true(all(c("rowid", "age", "income") %in% names(result)))
})


# Observation identifiers -------------------------------------------------

test_that("read_spss creates survey-specific observation IDs", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  haven::write_sav(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_spss(file, id = "test_survey")

  expect_equal(names(result)[1], "rowid")

  expect_equal(
    as.character(result$rowid),
    c("test_survey_1", "test_survey_2", "test_survey_3")
  )

  expect_false(anyDuplicated(result$rowid) > 0L)
})


test_that("read_spss preserves the generated rowid label", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  haven::write_sav(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_spss(file, id = "test_survey")

  expect_equal(
    labelled::var_label(result$rowid),
    "Unique ID"
  )
})


# Variable and value labels -----------------------------------------------

test_that("read_spss preserves value labels", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    response = haven::labelled(
      c(1, 2, 1),
      labels = c(Yes = 1, No = 2)
    )
  )

  haven::write_sav(x, file)

  result <- read_spss(file)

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


test_that("read_spss preserves variable labels", {
  file <- tempfile(fileext = ".sav")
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

  haven::write_sav(x, file)

  result <- read_spss(file)

  expect_equal(
    labelled::var_label(result$age),
    "Age in years"
  )

  expect_equal(
    labelled::var_label(result$response),
    "Survey response"
  )
})


test_that("read_spss preserves SPSS format metadata", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  haven::write_sav(
    data.frame(age = c(25, 35, 45)),
    file
  )

  original <- haven::read_spss(file)
  result <- read_spss(file)

  expect_equal(
    attr(result$age, "format.spss", exact = TRUE),
    attr(original$age, "format.spss", exact = TRUE)
  )
})


# Missing values ----------------------------------------------------------

test_that("read_spss preserves ordinary missing values", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  haven::write_sav(
    data.frame(age = c(25, NA_real_, 45)),
    file
  )

  result <- read_spss(file)

  expect_equal(
    as.numeric(result$age),
    c(25, NA_real_, 45)
  )

  expect_equal(sum(is.na(result$age)), 1L)
})


test_that("read_spss preserves user-defined missing values", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    response = haven::labelled_spss(
      c(1, 2, 99),
      labels = c(
        Yes = 1,
        No = 2,
        "No answer" = 99
      ),
      na_values = 99
    )
  )

  haven::write_sav(x, file)

  result <- read_spss(file, user_na = TRUE)

  expect_true(
    is.labelled_spss_survey(result$response)
  )

  expect_equal(
    labelled::na_values(result$response),
    99
  )

  expect_equal(
    vctrs::vec_data(result$response),
    c(1, 2, 99)
  )

  expect_equal(
    labelled::val_labels(result$response),
    c(Yes = 1, No = 2, "No answer" = 99)
  )
})


test_that("read_spss preserves user-defined missing ranges", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    response = haven::labelled_spss(
      c(1, 2, 98, 99),
      labels = c(
        Yes = 1,
        No = 2,
        Refused = 98,
        "No answer" = 99
      ),
      na_range = c(98, 99)
    )
  )

  haven::write_sav(x, file)

  result <- read_spss(file, user_na = TRUE)

  expect_equal(
    labelled::na_range(result$response),
    c(98, 99)
  )

  expect_equal(
    vctrs::vec_data(result$response),
    c(1, 2, 98, 99)
  )
})


test_that("read_spss preserves missing codes without value labels", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    age = haven::labelled_spss(
      c(25, 35, 999),
      na_values = 999
    )
  )

  haven::write_sav(x, file)

  result <- read_spss(file, user_na = TRUE)

  expect_equal(
    labelled::na_values(result$age),
    999
  )

  expect_equal(
    vctrs::vec_data(result$age),
    c(25, 35, 999)
  )
})


test_that("read_spss preserves missing ranges without value labels", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    age = haven::labelled_spss(
      c(25, 35, 998, 999),
      na_range = c(998, 999)
    )
  )

  haven::write_sav(x, file)

  result <- read_spss(file, user_na = TRUE)

  expect_equal(
    labelled::na_range(result$age),
    c(998, 999)
  )

  expect_equal(
    vctrs::vec_data(result$age),
    c(25, 35, 998, 999)
  )
})


test_that("read_spss respects user_na FALSE", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  x <- data.frame(
    response = haven::labelled_spss(
      c(1, 2, 99),
      labels = c(
        Yes = 1,
        No = 2,
        "No answer" = 99
      ),
      na_values = 99
    )
  )

  haven::write_sav(x, file)

  result <- read_spss(file, user_na = FALSE)

  expect_equal(
    vctrs::vec_data(result$response),
    c(1, 2, NA_real_)
  )

  expect_null(
    labelled::na_values(result$response)
  )
})


# Survey metadata and provenance ------------------------------------------

test_that("read_spss derives the default survey identifier", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  haven::write_sav(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_spss(file)

  expect_equal(
    attr(result, "id", exact = TRUE),
    fs::path_ext_remove(basename(file))
  )

  expect_equal(
    attr(result, "filename", exact = TRUE),
    basename(file)
  )
})


test_that("read_spss preserves explicit survey metadata", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  haven::write_sav(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_spss(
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


test_that("read_spss assigns a default survey title", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  haven::write_sav(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_spss(file)

  expect_equal(
    dataset::dataset_title(result),
    "Untitled Survey"
  )
})


test_that("read_spss records provenance attributes", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  haven::write_sav(
    data.frame(age = c(25, 35, 45)),
    file
  )

  result <- read_spss(file)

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

test_that("read_spss returns an empty survey for unreadable files", {
  file <- tempfile(fileext = ".sav")
  on.exit(unlink(file), add = TRUE)

  writeLines("Not a valid SPSS file", file)

  expect_warning(
    result <- read_spss(file),
    "Returning an empty survey"
  )

  expect_true(is.survey(result))
  expect_equal(nrow(result), 0L)
  expect_equal(ncol(result), 0L)
})


test_that("read_spss rejects nonexistent files", {
  file <- tempfile(fileext = ".sav")

  expect_error(
    read_spss(file),
    "is not a file"
  )
})
