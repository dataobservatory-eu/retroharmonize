# Test fixtures ------------------------------------------------------------

make_subset_surveys <- function() {
  list(
    survey_df(
      x = data.frame(
        rowid = c("1", "2"),
        q1 = c(10, 20),
        q2 = c(30, 40)
      ),
      identifier = "survey_1",
      filename = "survey_1.rds"
    ),
    survey_df(
      x = data.frame(
        rowid = c("3", "4"),
        q1 = c(50, 60),
        q2 = c(70, 80)
      ),
      identifier = "survey_2",
      filename = "survey_2.rds"
    )
  )
}


make_subset_crosswalk <- function() {
  tibble::tibble(
    id = c("survey_1", "survey_2"),
    filename = c("survey_1.rds", "survey_2.rds"),
    var_name_orig = c("q1", "q2"),
    var_name_target = c("response", "response")
  )
}


# In-memory workflow -------------------------------------------------------

test_that("subset_surveys accepts a single survey", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys[[1]],
    subset_vars = "q1"
  )

  expect_type(result, "list")
  expect_length(result, 1L)
  expect_true(is.survey(result[[1]]))
})


test_that("subset_surveys accepts multiple surveys", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys,
    subset_vars = "q1"
  )

  expect_length(result, 2L)

  expect_identical(
    vapply(result, survey_id, character(1)),
    c("survey_1", "survey_2")
  )
})


# Crosswalk interpretation -------------------------------------------------

test_that("subset_surveys selects variables by survey ID", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()

  result <- subset_surveys(
    survey_list = surveys,
    crosswalk_table = cw
  )

  expect_length(result, 2L)
  expect_named(result[[1]], c("rowid", "q1"))
  expect_named(result[[2]], c("rowid", "q2"))
})


test_that("Survey selection is independent of crosswalk row order", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()
  cw <- cw[c(2, 1), ]

  result <- subset_surveys(
    survey_list = surveys,
    crosswalk_table = cw
  )

  expect_length(result, 2L)

  expect_identical(
    vapply(result, survey_id, character(1)),
    c("survey_1", "survey_2")
  )

  expect_named(result[[1]], c("rowid", "q1"))
  expect_named(result[[2]], c("rowid", "q2"))
})


test_that("Survey selection retains the correct non-first survey", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()
  cw <- cw[2, ]

  result <- subset_surveys(
    survey_list = surveys,
    crosswalk_table = cw
  )

  expect_length(result, 1L)
  expect_identical(survey_id(result[[1]]), "survey_2")
  expect_named(result[[1]], c("rowid", "q2"))
  expect_equal(result[[1]]$q2, c(70, 80))
})


test_that("Crosswalk subsetting preserves original variable names", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()

  result <- subset_surveys(
    survey_list = surveys,
    crosswalk_table = cw
  )

  expect_true("q1" %in% names(result[[1]]))
  expect_false("response" %in% names(result[[1]]))
})


test_that("Unmatched crosswalks return no surveys", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()

  cw$id <- c("survey_3", "survey_4")
  cw$filename <- c("survey_3.rds", "survey_4.rds")

  result <- subset_surveys(
    survey_list = surveys,
    crosswalk_table = cw
  )

  expect_type(result, "list")
  expect_length(result, 0L)
})


# Export orchestration -----------------------------------------------------

test_that("subset_surveys returns multiple exported filenames", {
  surveys <- make_subset_surveys()

  directory <- tempfile()
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE), add = TRUE)

  result <- suppressMessages(
    subset_surveys(
      survey_list = surveys,
      subset_vars = "q1",
      export_path = directory
    )
  )

  expect_identical(
    result,
    c("survey_1_subset.rds", "survey_2_subset.rds")
  )

  expect_true(all(file.exists(file.path(directory, result))))
})


test_that("Crosswalk-driven export selects the correct survey", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()
  cw <- cw[2, ]

  directory <- tempfile()
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE), add = TRUE)

  result <- suppressMessages(
    subset_surveys(
      survey_list = surveys,
      crosswalk_table = cw,
      export_path = directory
    )
  )

  expect_identical(result, "survey_2_subset.rds")

  saved <- readRDS(file.path(directory, result))

  expect_identical(survey_id(saved), "survey_2")
  expect_named(saved, c("rowid", "q2"))
})


# File-based orchestration -------------------------------------------------

test_that("subset_surveys accepts explicit file paths", {
  surveys <- make_subset_surveys()

  directory <- tempfile()
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE), add = TRUE)

  path <- file.path(directory, "survey_1.rds")
  saveRDS(surveys[[1]], path)

  result <- subset_surveys(
    survey_list = NULL,
    survey_paths = path,
    subset_vars = "q1"
  )

  expect_length(result, 1L)
  expect_identical(survey_id(result[[1]]), "survey_1")
  expect_named(result[[1]], c("rowid", "q1"))
})


test_that("subset_surveys selects files referenced by a crosswalk", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()

  directory <- tempfile()
  dir.create(directory)
  on.exit(unlink(directory, recursive = TRUE), add = TRUE)

  saveRDS(
    surveys[[1]],
    file.path(directory, "survey_1.rds")
  )

  saveRDS(
    surveys[[2]],
    file.path(directory, "survey_2.rds")
  )

  result <- subset_surveys(
    survey_list = NULL,
    crosswalk_table = cw[2, ],
    import_path = directory
  )

  expect_length(result, 1L)
  expect_identical(survey_id(result[[1]]), "survey_2")
  expect_named(result[[1]], c("rowid", "q2"))
})


# Input validation ---------------------------------------------------------

test_that("subset_surveys rejects invalid survey objects", {
  expect_error(
    subset_surveys(
      survey_list = list(data.frame(x = 1:3)),
      subset_vars = "x"
    ),
    "are not surveys",
    fixed = TRUE
  )
})


test_that("subset_surveys rejects nonexistent survey files", {
  expect_error(
    subset_surveys(
      survey_list = NULL,
      survey_paths = tempfile(fileext = ".rds"),
      subset_vars = "q1"
    ),
    "The following files were not found:",
    fixed = TRUE
  )
})


test_that("subset_surveys rejects invalid export directories", {
  expect_error(
    subset_surveys(
      survey_list = make_subset_surveys(),
      subset_vars = "q1",
      export_path = tempfile()
    ),
    "export_path",
    fixed = TRUE
  )
})


test_that("subset_surveys rejects invalid import directories", {
  expect_error(
    subset_surveys(
      survey_list = NULL,
      crosswalk_table = make_subset_crosswalk(),
      import_path = tempfile()
    ),
    "import_path",
    fixed = TRUE
  )
})

test_that("subset_surveys rejects missing survey sources", {
  expect_error(
    subset_surveys(),
    "No surveys or survey file paths were supplied.",
    fixed = TRUE
  )
})
