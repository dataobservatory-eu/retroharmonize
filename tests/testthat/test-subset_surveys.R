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


# In-memory subsetting -----------------------------------------------------

test_that("subset_surveys accepts a single survey", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys[[1]],
    subset_vars = "q1"
  )

  expect_type(result, "list")
  expect_length(result, 1L)
  expect_true(is.survey(result[[1]]))
  expect_named(result[[1]], c("rowid", "q1"))
})


test_that("subset_surveys accepts multiple surveys", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys,
    subset_vars = "q1"
  )

  expect_length(result, 2L)
  expect_true(all(vapply(result, is.survey, logical(1))))

  expect_named(result[[1]], c("rowid", "q1"))
  expect_named(result[[2]], c("rowid", "q1"))
})


test_that("subset_surveys accepts legacy survey objects", {
  s <- survey(
    object = data.frame(
      rowid = c("1", "2"),
      q1 = c(10, 20),
      q2 = c(30, 40)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- subset_surveys(
    survey_list = s,
    subset_vars = "q1"
  )

  expect_length(result, 1L)
  expect_true(is.survey(result[[1]]))
  expect_named(result[[1]], c("rowid", "q1"))
})


test_that("subset_surveys preserves observations", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys,
    subset_vars = "q1"
  )

  expect_equal(nrow(result[[1]]), 2L)
  expect_equal(nrow(result[[2]]), 2L)

  expect_identical(result[[1]]$rowid, c("1", "2"))
  expect_identical(result[[2]]$rowid, c("3", "4"))

  expect_equal(result[[1]]$q1, c(10, 20))
  expect_equal(result[[2]]$q1, c(50, 60))
})


test_that("subset_surveys preserves survey identifiers", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys,
    subset_vars = "q1"
  )

  expect_identical(
    vapply(result, survey_id, character(1)),
    c("survey_1", "survey_2")
  )
})


test_that("subset_surveys updates subset filenames", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys,
    subset_vars = "q1",
    subset_name = "tested"
  )

  expect_identical(
    attr(result[[1]], "filename"),
    "survey_1_tested.rds"
  )

  expect_identical(
    attr(result[[2]], "filename"),
    "survey_2_tested.rds"
  )
})


test_that("subset_surveys does not modify source surveys", {
  surveys <- make_subset_surveys()
  original <- surveys

  subset_surveys(
    survey_list = surveys,
    subset_vars = "q1",
    subset_name = "tested"
  )

  expect_identical(surveys, original)
})


test_that("subset_surveys retains rowid only once", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys,
    subset_vars = c("rowid", "q1", "q1")
  )

  expect_named(result[[1]], c("rowid", "q1"))
})


test_that("subset_surveys tolerates unavailable variables", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys,
    subset_vars = c("q1", "unavailable")
  )

  expect_named(result[[1]], c("rowid", "q1"))
})


test_that("subset_surveys retains all variables by default", {
  surveys <- make_subset_surveys()

  result <- subset_surveys(
    survey_list = surveys
  )

  expect_named(result[[1]], names(surveys[[1]]))
  expect_named(result[[2]], names(surveys[[2]]))
})


test_that("subset_surveys supports custom observation identifiers", {
  s <- survey_df(
    x = data.frame(
      observation_id = c("1", "2"),
      q1 = c(10, 20),
      q2 = c(30, 40)
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  result <- subset_surveys(
    survey_list = s,
    rowid = "observation_id",
    subset_vars = "q1"
  )

  expect_named(
    result[[1]],
    c("observation_id", "q1")
  )
})


# Crosswalk-driven subsetting ----------------------------------------------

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

  expect_equal(result[[1]]$q1, c(10, 20))
  expect_equal(result[[2]]$q2, c(70, 80))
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


# Label preservation -------------------------------------------------------

test_that("subset_surveys preserves variable and value labels", {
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

  result <- subset_surveys(
    survey_list = s,
    subset_vars = "q1"
  )

  expect_identical(result[[1]]$q1, s$q1)

  expect_identical(
    labelled::var_label(result[[1]]$q1),
    "Survey response"
  )

  expect_identical(
    labelled::val_labels(result[[1]]$q1),
    c(Yes = 1, No = 0)
  )
})


# File export --------------------------------------------------------------

test_that("subset_surveys exports readable RDS files", {
  surveys <- make_subset_surveys()

  export_dir <- tempfile()
  dir.create(export_dir)
  on.exit(unlink(export_dir, recursive = TRUE), add = TRUE)

  result <- suppressMessages(
    subset_surveys(
      survey_list = surveys,
      subset_vars = "q1",
      export_path = export_dir
    )
  )

  expect_type(result, "character")
  expect_length(result, 2L)

  expect_true(
    all(file.exists(file.path(export_dir, result)))
  )

  saved <- readRDS(file.path(export_dir, result[[1]]))

  expect_true(is.survey(saved))
  expect_named(saved, c("rowid", "q1"))
  expect_equal(saved$q1, c(10, 20))
})


test_that("Exported survey metadata matches the exported filename", {
  surveys <- make_subset_surveys()

  export_dir <- tempfile()
  dir.create(export_dir)
  on.exit(unlink(export_dir, recursive = TRUE), add = TRUE)

  result <- suppressMessages(
    subset_surveys(
      survey_list = surveys[[1]],
      subset_vars = "q1",
      subset_name = "tested",
      export_path = export_dir
    )
  )

  expect_identical(result, "survey_1_tested.rds")

  saved <- readRDS(file.path(export_dir, result))

  expect_identical(
    attr(saved, "filename"),
    "survey_1_tested.rds"
  )
})


test_that("Crosswalk-driven export selects the correct survey", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()
  cw <- cw[2, ]

  export_dir <- tempfile()
  dir.create(export_dir)
  on.exit(unlink(export_dir, recursive = TRUE), add = TRUE)

  result <- suppressMessages(
    subset_surveys(
      survey_list = surveys,
      crosswalk_table = cw,
      export_path = export_dir
    )
  )

  expect_identical(result, "survey_2_subset.rds")

  saved <- readRDS(file.path(export_dir, result))

  expect_identical(survey_id(saved), "survey_2")
  expect_named(saved, c("rowid", "q2"))
  expect_equal(saved$q2, c(70, 80))
})


# File-based subsetting ----------------------------------------------------

test_that("subset_surveys reads surveys from explicit file paths", {
  surveys <- make_subset_surveys()

  import_dir <- tempfile()
  dir.create(import_dir)
  on.exit(unlink(import_dir, recursive = TRUE), add = TRUE)

  survey_path <- file.path(import_dir, "survey_1.rds")
  saveRDS(surveys[[1]], survey_path)

  result <- subset_surveys(
    survey_list = NULL,
    survey_paths = survey_path,
    subset_vars = "q1"
  )

  expect_length(result, 1L)
  expect_true(is.survey(result[[1]]))
  expect_named(result[[1]], c("rowid", "q1"))
  expect_equal(result[[1]]$q1, c(10, 20))
})


test_that("subset_surveys reads files referenced by a crosswalk", {
  surveys <- make_subset_surveys()
  cw <- make_subset_crosswalk()

  import_dir <- tempfile()
  dir.create(import_dir)
  on.exit(unlink(import_dir, recursive = TRUE), add = TRUE)

  saveRDS(
    surveys[[1]],
    file.path(import_dir, "survey_1.rds")
  )

  saveRDS(
    surveys[[2]],
    file.path(import_dir, "survey_2.rds")
  )

  result <- subset_surveys(
    survey_list = NULL,
    crosswalk_table = cw,
    import_path = import_dir
  )

  expect_length(result, 2L)
  expect_named(result[[1]], c("rowid", "q1"))
  expect_named(result[[2]], c("rowid", "q2"))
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
  surveys <- make_subset_surveys()

  expect_error(
    subset_surveys(
      survey_list = surveys,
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
