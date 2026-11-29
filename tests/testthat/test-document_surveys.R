test_that("document_surveys documents bundled example surveys", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- file.path(
    examples_dir,
    c("ZA5913.rds", "ZA6863.rds", "ZA7576.rds")
  )

  example_surveys <- read_surveys(survey_files)

  documented <- document_surveys(example_surveys)

  expect_s3_class(documented, "data.frame")
  expect_equal(nrow(documented), 3L)

  expect_equal(
    documented$id,
    c("ZA5913", "ZA6863", "ZA7576")
  )

  expect_equal(
    documented$filename,
    basename(survey_files)
  )
})


test_that("document_surveys returns the expected columns", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- document_surveys(list(s))

  expect_identical(
    names(result),
    c("id", "filename", "ncol", "nrow", "object_size")
  )

  expect_equal(result$id, "survey_1")
  expect_equal(result$filename, "survey_1.rds")
  expect_equal(result$ncol, ncol(s))
  expect_equal(result$nrow, nrow(s))

  expect_equal(
    result$object_size,
    as.numeric(utils::object.size(s))
  )
})


test_that("document_surveys preserves survey list order", {
  s1 <- survey(
    data.frame(rowid = 1:3, q1 = 1:3),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  s2 <- survey(
    data.frame(rowid = 1:5, q1 = 1:5),
    id = "survey_2",
    filename = "survey_2.rds"
  )

  result <- document_surveys(list(s2, s1))

  expect_equal(result$id, c("survey_2", "survey_1"))
  expect_equal(result$nrow, c(5L, 3L))
})


test_that("document_surveys records the original list expression", {
  s <- survey(
    data.frame(rowid = 1:3, q1 = 1:3),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  survey_list <- list(s)

  result <- document_surveys(survey_list)

  expect_identical(
    attr(result, "original_list"),
    "survey_list"
  )
})


test_that("document_surveys supports survey_df objects", {
  s <- survey_df(
    tibble::tibble(
      rowid = c("1", "2"),
      q1 = c(10, 20)
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  result <- document_surveys(list(s))

  expect_equal(result$id, "survey_1")
  expect_equal(result$filename, "survey_1.rds")
  expect_equal(result$nrow, nrow(s))
  expect_equal(result$ncol, ncol(s))

  expect_equal(
    result$object_size,
    as.numeric(utils::object.size(s))
  )
})


test_that("document_surveys supports mixed survey classes", {
  s1 <- survey(
    data.frame(rowid = 1:3, q1 = 1:3),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  s2 <- survey_df(
    tibble::tibble(
      rowid = c("1", "2"),
      q1 = c(10, 20)
    ),
    identifier = "survey_2",
    filename = "survey_2.rds"
  )

  result <- document_surveys(list(s1, s2))

  expect_equal(nrow(result), 2L)
  expect_equal(result$id, c("survey_1", "survey_2"))
  expect_equal(result$nrow, c(3L, 2L))
})


test_that("document_surveys does not modify source surveys", {
  s <- survey(
    data.frame(rowid = 1:3, q1 = 1:3),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  original <- s

  result <- document_surveys(list(s))

  expect_identical(s, original)
  expect_equal(nrow(result), 1L)
})


test_that("document_surveys documents source files", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- file.path(
    examples_dir,
    c("ZA5913.rds", "ZA6863.rds", "ZA7576.rds")
  )

  result <- suppressMessages(
    document_surveys(survey_paths = survey_files)
  )

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), 3L)

  expect_identical(
    names(result),
    c(
      "id", "filename", "ncol", "nrow", "object_size",
      "file_size", "accessed", "last_modified"
    )
  )

  expect_equal(
    result$id,
    c("ZA5913", "ZA6863", "ZA7576")
  )

  expect_equal(result$filename, basename(survey_files))
  expect_equal(result$file_size, file.info(survey_files)$size)

  expect_true(all(result$nrow > 0))
  expect_true(all(result$ncol > 0))
  expect_true(all(result$object_size > 0))

  expect_false(anyNA(result$accessed))
  expect_false(anyNA(result$last_modified))
})


test_that("document_surveys forwards the custom import function", {
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file), add = TRUE)

  saveRDS(
    data.frame(rowid = 1:3, q1 = 1:3),
    file
  )

  importer_called <- FALSE

  custom_importer <- function(file_path, ...) {
    importer_called <<- TRUE

    survey(
      data.frame(rowid = 1:5, q1 = 1:5),
      id = "custom_survey",
      filename = basename(file_path)
    )
  }

  result <- suppressMessages(
    document_surveys(
      survey_paths = file,
      .f = custom_importer
    )
  )

  expect_true(importer_called)
  expect_equal(result$nrow, 5)
})


test_that("document_surveys prioritizes in-memory surveys", {
  s <- survey(
    data.frame(rowid = 1:3, q1 = 1:3),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- document_surveys(
    survey_list = list(s),
    survey_paths = tempfile(fileext = ".rds")
  )

  expect_equal(result$id, "survey_1")
  expect_equal(nrow(result), 1L)
  expect_false("file_size" %in% names(result))
})


test_that("document_surveys rejects missing inputs", {
  expect_error(
    document_surveys(),
    "must be supplied"
  )
})


test_that("document_surveys rejects invalid survey objects", {
  expect_error(
    document_surveys(
      survey_list = list(data.frame(q1 = 1:3))
    )
  )
})


test_that("document_surveys rejects nonexistent files", {
  file <- tempfile(fileext = ".rds")

  expect_error(
    document_surveys(survey_paths = file),
    "not found"
  )
})


test_that("document_waves delegates to document_surveys", {
  s <- survey(
    data.frame(rowid = 1:3, q1 = 1:3),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  waves <- list(s)

  expect_warning(
    result <- document_waves(waves),
    "deprecated"
  )

  expected <- document_surveys(waves)

  attr(result, "original_list") <- NULL
  attr(expected, "original_list") <- NULL

  expect_identical(result, expected)
})
