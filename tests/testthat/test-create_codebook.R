test_that("create_codebook works with metadata input", {
  survey <- read_rds(
    system.file("examples", "ZA7576.rds", package = "retroharmonize")
  )

  metadata <- metadata_create(survey)
  metadata$user_var <- paste0(seq_len(nrow(metadata)), "_user")

  codebook <- create_codebook(metadata = metadata)

  expect_s3_class(codebook, "data.frame")
  expect_true("user_var" %in% names(codebook))
})


test_that("create_codebook works with survey input", {
  survey <- read_rds(
    system.file("examples", "ZA7576.rds", package = "retroharmonize")
  )

  codebook <- create_codebook(survey = survey)

  expect_s3_class(codebook, "data.frame")
  expect_true(all(
    c("entry", "val_code_orig", "val_label_orig", "label_range") %in%
      names(codebook)
  ))
})


test_that("codebook_waves_create emits deprecation warning", {
  examples_dir <- system.file("examples", package = "retroharmonize")
  survey_files <- dir(examples_dir, pattern = "\\.rds$")
  surveys <- read_surveys(
    file.path(examples_dir, survey_files),
    export_path = NULL
  )

  expect_warning(
    codebook_waves_create(waves = surveys),
    class = "deprecatedWarning"
  )
})


test_that("codebook_surveys_create combines surveys correctly", {
  examples_dir <- system.file("examples", package = "retroharmonize")
  survey_files <- dir(examples_dir, pattern = "\\.rds$")
  surveys <- read_surveys(
    file.path(examples_dir, survey_files),
    export_path = NULL
  )

  codebook <- codebook_surveys_create(survey_list = surveys)

  expect_s3_class(codebook, "data.frame")
  expect_true(all(survey_files %in% unique(codebook$filename)))
  expect_true(all(c("valid", "missing") %in% unique(codebook$label_range)))
})


test_that("create_codebook fails with invalid input", {
  expect_error(
    create_codebook(survey = data.frame()),
    regexp = "must be a survey or survey_df object"
  )

  expect_error(
    create_codebook(metadata = NULL, survey = NULL),
    regexp = "Either 'metadata' or 'survey' must be supplied",
    fixed = TRUE
  )
})

test_that("create_codebook supports survey_df objects", {
  s <- survey_df(
    x = tibble::tibble(
      rowid = c("1", "2"),
      q1 = haven::labelled(
        c(1, 2),
        labels = c(Yes = 1, No = 2)
      )
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  result <- create_codebook(survey = s)

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), 2L)
  expect_equal(unique(result$id), "survey_1")
})

test_that("codebook_surveys_create supports mixed survey classes", {
  x <- tibble::tibble(
    rowid = c("1", "2"),
    q1 = haven::labelled(
      c(1, 2),
      labels = c(Yes = 1, No = 2)
    )
  )

  s1 <- survey(
    object = x,
    id = "survey_1",
    filename = "survey_1.rds"
  )

  s2 <- survey_df(
    x = x,
    identifier = "survey_2",
    filename = "survey_2.rds"
  )

  result <- codebook_surveys_create(list(s1, s2))

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), 4L)
  expect_setequal(result$id, c("survey_1", "survey_2"))
})
