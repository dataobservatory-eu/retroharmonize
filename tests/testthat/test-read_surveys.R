test_that("read_surveys() reads the correct file", {
  examples_dir <- system.file("examples", package = "retroharmonize")
  my_rds_files <- file.path(examples_dir, dir(examples_dir)[grepl(
    ".rds",
    dir(examples_dir)
  )])
  example_surveys <- read_surveys(survey_paths = my_rds_files)
  expect_equal(
    attr(read_survey(file_path = my_rds_files[1]), "filename"),
    fs::path_file(my_rds_files[1])
  )
})

test_that("read_surveys() error if file does not exists", {
  expect_error(read_surveys(tempfile(), .f = "read_csv", export_path = NULL))
})


test_that("read_surveys() reads all files", {
  examples_dir <- system.file("examples", package = "retroharmonize")
  my_rds_files <- file.path(examples_dir, dir(examples_dir)[grepl(
    ".rds",
    dir(examples_dir)
  )])
  example_surveys <- read_surveys(survey_paths = my_rds_files)
  expect_equal(length(example_surveys), 3)
})


test_that("find_import_function() detects file formats", {
  expect_equal(
    find_import_function("test.sav"),
    "read_spss"
  )

  expect_equal(
    find_import_function("test.por"),
    "read_spss"
  )

  expect_equal(
    find_import_function("test.dta"),
    "read_dta"
  )

  expect_equal(
    find_import_function("test.rds"),
    "read_rds"
  )

  expect_equal(
    find_import_function("test.csv"),
    "read_csv"
  )
})


test_that("find_import_function() errors on unsupported formats", {
  expect_error(
    find_import_function("test.xlsx")
  )
})


test_that("read_surveys() skips missing files with warning", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  existing_file <- file.path(
    examples_dir,
    "ZA7576.rds"
  )

  missing_file <- tempfile(fileext = ".rds")

  expect_warning({
    surveys <- read_surveys(
      c(existing_file, missing_file)
    )
  })

  expect_equal(length(surveys), 1)
})


test_that("read_surveys() exports surveys to rds", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  my_rds_files <- file.path(
    examples_dir,
    dir(examples_dir)[grepl(
      ".rds",
      dir(examples_dir)
    )]
  )

  export_dir <- tempdir()

  exported <- read_surveys(
    survey_paths = my_rds_files,
    export_path = export_dir
  )

  expect_true(
    all(file.exists(
      file.path(export_dir, exported)
    ))
  )
})


test_that("read_survey() retains filename metadata", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  file1 <- file.path(
    examples_dir,
    "ZA7576.rds"
  )

  survey <- read_survey(file1)

  expect_equal(
    attr(survey, "filename"),
    "ZA7576.rds"
  )
})


test_that("read_surveys() propagates ids and dois", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  file1 <- file.path(
    examples_dir,
    "ZA7576.rds"
  )

  surveys <- read_surveys(
    survey_paths = file1,
    ids = "ZA7576",
    dois = "10.4232/example"
  )

  expect_equal(
    attr(surveys[[1]], "id"),
    "ZA7576"
  )
})


test_that("read_survey accepts an import function object", {
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file), add = TRUE)

  saveRDS(data.frame(q1 = 1:3), file)

  custom_importer <- function(file_path, ...) {
    survey(
      data.frame(rowid = 1:5, q1 = 1:5),
      id = "custom_survey",
      filename = basename(file_path)
    )
  }

  result <- read_survey(
    file_path = file,
    .f = custom_importer
  )

  expect_true(is.survey(result))
  expect_equal(nrow(result), 5L)
  expect_equal(attr(result, "id"), "custom_survey")
})


test_that("read_survey accepts a supported import function name", {
  file <- system.file(
    "examples",
    "ZA7576.rds",
    package = "retroharmonize"
  )

  result <- read_survey(
    file_path = file,
    .f = "read_rds"
  )

  expect_true(is.survey(result))
  expect_equal(attr(result, "filename"), "ZA7576.rds")
})


test_that("read_survey rejects unknown import function names", {
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file), add = TRUE)

  saveRDS(data.frame(q1 = 1:3), file)

  expect_error(
    read_survey(
      file_path = file,
      .f = "unknown_importer"
    ),
    "Unknown import function"
  )
})


test_that("read_survey rejects invalid importer specifications", {
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file), add = TRUE)

  saveRDS(data.frame(q1 = 1:3), file)

  expect_error(
    read_survey(file_path = file, .f = 123),
    "Import function"
  )

  expect_error(
    read_survey(
      file_path = file,
      .f = c("read_rds", "read_csv")
    ),
    "Import function"
  )
})


test_that("read_survey forwards additional importer arguments", {
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file), add = TRUE)

  saveRDS(data.frame(q1 = 1:3), file)

  custom_importer <- function(file_path, multiplier, ...) {
    survey(
      data.frame(
        rowid = 1:3,
        q1 = (1:3) * multiplier
      ),
      id = "custom_survey",
      filename = basename(file_path)
    )
  }

  result <- read_survey(
    file_path = file,
    .f = custom_importer,
    multiplier = 10
  )

  expect_equal(result$q1, c(10, 20, 30))
})


test_that("read_surveys forwards custom import functions", {
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file), add = TRUE)

  saveRDS(data.frame(q1 = 1:3), file)

  custom_importer <- function(file_path, ...) {
    survey(
      data.frame(rowid = 1:5, q1 = 1:5),
      id = "custom_survey",
      filename = basename(file_path)
    )
  }

  result <- read_surveys(
    survey_paths = file,
    .f = custom_importer
  )

  expect_length(result, 1L)
  expect_true(is.survey(result[[1]]))
  expect_equal(nrow(result[[1]]), 5L)
})


test_that("read_surveys rejects mismatched identifier lengths", {
  files <- c(
    system.file(
      "examples",
      "ZA5913.rds",
      package = "retroharmonize"
    ),
    system.file(
      "examples",
      "ZA7576.rds",
      package = "retroharmonize"
    )
  )

  expect_error(
    read_surveys(
      survey_paths = files,
      ids = "survey_1"
    ),
    "Length of 'ids'"
  )
})


test_that("read_surveys rejects mismatched DOI lengths", {
  files <- c(
    system.file(
      "examples",
      "ZA5913.rds",
      package = "retroharmonize"
    ),
    system.file(
      "examples",
      "ZA7576.rds",
      package = "retroharmonize"
    )
  )

  expect_error(
    read_surveys(
      survey_paths = files,
      dois = "10.1234/example"
    ),
    "Length of 'dois'"
  )
})


test_that("find_import_function ignores extension case", {
  expect_equal(find_import_function("test.SAV"), "read_spss")
  expect_equal(find_import_function("test.POR"), "read_spss")
  expect_equal(find_import_function("test.DTA"), "read_dta")
  expect_equal(find_import_function("test.RDS"), "read_rds")
  expect_equal(find_import_function("test.CSV"), "read_csv")
})


test_that("read_survey returns NULL after an import failure", {
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file), add = TRUE)

  saveRDS(data.frame(q1 = 1:3), file)

  failing_importer <- function(file_path, ...) {
    stop("Simulated import failure")
  }

  result <- suppressMessages(
    read_survey(
      file_path = file,
      .f = failing_importer
    )
  )

  expect_null(result)
})


test_that("read_survey returns to memory if export is unavailable", {
  file <- system.file(
    "examples",
    "ZA7576.rds",
    package = "retroharmonize"
  )

  expect_warning(
    result <- read_survey(
      file_path = file,
      export_path = tempfile()
    ),
    "returning to memory"
  )

  expect_true(is.survey(result))
})
