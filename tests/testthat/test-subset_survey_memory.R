# Test fixture -------------------------------------------------------------

make_memory_survey <- function() {
  survey_df(
    x = data.frame(
      rowid = c("1", "2"),
      q1 = c(10, 20),
      q2 = c(30, 40)
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )
}


# Variable selection -------------------------------------------------------

test_that("subset_survey_memory retains requested variables", {
  s <- make_memory_survey()

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = "q1"
  )

  expect_named(result, c("rowid", "q1"))
})


test_that("subset_survey_memory retains all variables by default", {
  s <- make_memory_survey()

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = NULL
  )

  expect_named(result, names(s))
})


test_that("subset_survey_memory retains rowid only once", {
  s <- make_memory_survey()

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = c("rowid", "q1", "q1")
  )

  expect_named(result, c("rowid", "q1"))
})


test_that("subset_survey_memory tolerates unavailable variables", {
  s <- make_memory_survey()

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = c("q1", "unavailable")
  )

  expect_named(result, c("rowid", "q1"))
})


test_that("subset_survey_memory supports custom row identifiers", {
  s <- make_memory_survey()
  s$observation_id <- c("a", "b")

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = "q1",
    rowid = "observation_id"
  )

  expect_named(result, c("observation_id", "q1"))
  expect_identical(result$observation_id, c("a", "b"))
})


# Data integrity -----------------------------------------------------------

test_that("subset_survey_memory preserves observations", {
  s <- make_memory_survey()

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = "q1"
  )

  expect_equal(nrow(result), nrow(s))
  expect_identical(result$rowid, s$rowid)
  expect_identical(result$q1, s$q1)
})


test_that("subset_survey_memory does not modify the source", {
  s <- make_memory_survey()
  original <- s

  subset_survey_memory(
    this_survey = s,
    subset_vars = "q1"
  )

  expect_identical(s, original)
})


test_that("subset_survey_memory preserves variable and value labels", {
  s <- survey_df(
    x = data.frame(
      rowid = c("1", "2"),
      q1 = haven::labelled(
        c(1, 0),
        labels = c(Yes = 1, No = 0),
        label = "Survey response"
      )
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = "q1"
  )

  expect_identical(result$q1, s$q1)

  expect_identical(
    labelled::var_label(result$q1),
    "Survey response"
  )

  expect_identical(
    labelled::val_labels(result$q1),
    c(Yes = 1, No = 0)
  )
})


# Survey metadata ----------------------------------------------------------

test_that("subset_survey_memory preserves survey_df metadata", {
  s <- make_memory_survey()

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = "q1"
  )

  expect_s3_class(result, "survey_df")
  expect_identical(survey_id(result), survey_id(s))
})


test_that("subset_survey_memory preserves legacy survey metadata", {
  s <- survey(
    object = data.frame(
      rowid = c("1", "2"),
      q1 = c(10, 20),
      q2 = c(30, 40)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = "q1"
  )

  expect_s3_class(result, "survey")
  expect_identical(survey_id(result), survey_id(s))
  expect_named(result, c("rowid", "q1"))

  expect_identical(
    attr(result, "filename"),
    "survey_1_subset.rds"
  )
})


test_that("subset_survey_memory updates subset filenames", {
  s <- make_memory_survey()

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = "q1",
    subset_name = "tested"
  )

  expect_identical(
    attr(result, "filename"),
    "survey_1_tested.rds"
  )
})


test_that("subset_survey_memory records subset size", {
  s <- make_memory_survey()

  result <- subset_survey_memory(
    this_survey = s,
    subset_vars = "q1"
  )

  expect_type(attr(result, "subset_size"), "double")
  expect_gt(attr(result, "subset_size"), 0)
})


# Serialization ------------------------------------------------------------

test_that("subset_survey_memory exports readable RDS files", {
  s <- make_memory_survey()

  export_dir <- tempfile()
  dir.create(export_dir)
  on.exit(unlink(export_dir, recursive = TRUE), add = TRUE)

  result <- suppressMessages(
    subset_survey_memory(
      this_survey = s,
      subset_vars = "q1",
      export_path = export_dir
    )
  )

  expect_identical(result, "survey_1_subset.rds")

  path <- file.path(export_dir, result)

  expect_true(file.exists(path))

  saved <- readRDS(path)

  expect_s3_class(saved, "survey_df")
  expect_named(saved, c("rowid", "q1"))
  expect_identical(saved$q1, s$q1)
  expect_identical(survey_id(saved), survey_id(s))
})


test_that("subset_survey_memory preserves custom export filenames", {
  s <- make_memory_survey()

  export_dir <- tempfile()
  dir.create(export_dir)
  on.exit(unlink(export_dir, recursive = TRUE), add = TRUE)

  result <- suppressMessages(
    subset_survey_memory(
      this_survey = s,
      subset_vars = "q1",
      subset_name = "tested",
      export_path = export_dir
    )
  )

  expect_identical(result, "survey_1_tested.rds")

  saved <- readRDS(file.path(export_dir, result))

  expect_identical(attr(saved, "filename"), result)
})
