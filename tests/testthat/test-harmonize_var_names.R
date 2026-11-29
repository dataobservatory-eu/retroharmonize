test_that("harmonize_var_names() returns a list", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- dir(
    examples_dir,
    pattern = "\\.rds$"
  )

  example_surveys <- read_surveys(
    file.path(examples_dir, survey_files)
  )

  metadata <- metadata_create(
    example_surveys
  )

  metadata$var_name_suggested <-
    metadata$var_name_orig

  result <- harmonize_var_names(
    survey_list = example_surveys,
    metadata = metadata
  )

  expect_true(is.list(result))
  expect_equal(length(result), length(example_surveys))
})

test_that("harmonize_var_names() preserves survey dimensions", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- dir(
    examples_dir,
    pattern = "\\.rds$"
  )

  example_surveys <- read_surveys(
    file.path(examples_dir, survey_files)
  )

  metadata <- metadata_create(
    example_surveys
  )

  metadata$var_name_suggested <-
    metadata$var_name_orig

  result <- harmonize_var_names(
    survey_list = example_surveys,
    metadata = metadata
  )

  expect_equal(
    nrow(result[[1]]),
    nrow(example_surveys[[1]])
  )

  expect_equal(
    ncol(result[[1]]),
    ncol(example_surveys[[1]])
  )
})

test_that("harmonize_var_names() renames variables", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- dir(
    examples_dir,
    pattern = "\\.rds$"
  )

  example_surveys <- read_surveys(
    file.path(examples_dir, survey_files)
  )

  metadata <- metadata_create(
    example_surveys
  )

  metadata$var_name_suggested <-
    metadata$var_name_orig

  metadata$var_name_suggested[
    metadata$var_name_orig == "rowid"
  ] <- "uniqid"

  result <- harmonize_var_names(
    survey_list = example_surveys,
    metadata = metadata
  )

  expect_true(
    "uniqid" %in% names(result[[1]])
  )

  expect_false(
    "rowid" %in% names(result[[1]])
  )
})

test_that("harmonize_var_names() subsets variables", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- dir(
    examples_dir,
    pattern = "\\.rds$"
  )

  example_surveys <- read_surveys(
    file.path(examples_dir, survey_files)
  )

  metadata <- metadata_create(
    example_surveys
  )

  metadata <- metadata %>%
    filter(
      var_name_orig %in% c(
        "rowid",
        "w1"
      )
    ) %>%
    mutate(
      var_name_suggested = var_name_orig
    )

  result <- harmonize_var_names(
    survey_list = example_surveys,
    metadata = metadata
  )

  expect_equal(
    names(result[[1]]),
    c("rowid", "w1")
  )
})

test_that("harmonize_var_names() errors on missing metadata columns", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- dir(
    examples_dir,
    pattern = "\\.rds$"
  )

  example_surveys <- read_surveys(
    file.path(examples_dir, survey_files)
  )

  metadata <- metadata_create(
    example_surveys
  )

  metadata$wrong_name <-
    metadata$var_name_orig

  expect_error(
    harmonize_var_names(
      survey_list = example_surveys,
      metadata = metadata,
      new = "var_name_suggested"
    )
  )
})

test_that("harmonize_var_names() warns when metadata is missing for a survey", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- dir(
    examples_dir,
    pattern = "\\.rds$"
  )

  example_surveys <- read_surveys(
    file.path(examples_dir, survey_files)
  )

  metadata <- metadata_create(
    example_surveys
  )

  metadata$var_name_suggested <-
    metadata$var_name_orig

  metadata <- metadata[
    metadata$filename != attr(example_surveys[[1]], "filename"),
  ]

  expect_warning(
    harmonize_var_names(
      survey_list = example_surveys,
      metadata = metadata
    )
  )
})

test_that("harmonize_var_names() preserves survey class", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  survey_files <- dir(
    examples_dir,
    pattern = "\\.rds$"
  )

  example_surveys <- read_surveys(
    file.path(examples_dir, survey_files)
  )

  metadata <- metadata_create(
    example_surveys
  )

  metadata$var_name_suggested <-
    metadata$var_name_orig

  result <- harmonize_var_names(
    survey_list = example_surveys,
    metadata = metadata
  )

  expect_true(
    inherits(result[[1]], "survey")
  )
})


test_that("harmonize_var_names preserves survey attributes", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds",
    doi = "10.1234/example"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = c("rowid", "q1"),
    var_name_suggested = c("rowid", "age")
  )

  result <- harmonize_var_names(
    list(s),
    metadata,
    rowids = FALSE
  )[[1]]

  expect_identical(attr(result, "id"), attr(s, "id"))
  expect_identical(attr(result, "filename"), attr(s, "filename"))
  expect_identical(attr(result, "doi"), attr(s, "doi"))
  expect_identical(class(result), class(s))
})


test_that("harmonize_var_names preserves observation values", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = "q1",
    var_name_suggested = "age"
  )

  result <- harmonize_var_names(
    list(s),
    metadata,
    rowids = FALSE
  )[[1]]

  expect_identical(result$age, s$q1)
  expect_equal(nrow(result), nrow(s))
  expect_identical(names(result), "age")
})


test_that("harmonize_var_names preserves value labels", {
  s <- survey(
    tibble::tibble(
      rowid = 1:3,
      q1 = haven::labelled_spss(
        c(1, 2, 99),
        labels = c(Yes = 1, No = 2, Refused = 99),
        na_values = 99,
        label = "Survey question"
      )
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = "q1",
    var_name_suggested = "response"
  )

  result <- harmonize_var_names(
    list(s),
    metadata,
    rowids = FALSE
  )[[1]]

  expect_identical(result$response, s$q1)
})


test_that("harmonize_var_names supports survey_df objects", {
  s <- survey_df(
    tibble::tibble(
      rowid = c("1", "2"),
      q1 = c(10, 20)
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = "q1",
    var_name_suggested = "age"
  )

  result <- harmonize_var_names(
    list(s),
    metadata,
    rowids = FALSE
  )[[1]]

  expect_s3_class(result, "survey_df")
  expect_identical(result$age, s$q1)
  expect_identical(attr(result, "id"), attr(s, "id"))
  expect_identical(attr(result, "filename"), attr(s, "filename"))
})


test_that("harmonize_var_names supports custom metadata columns", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    source = "q1",
    target = "age"
  )

  result <- harmonize_var_names(
    list(s),
    metadata,
    old = "source",
    new = "target",
    rowids = FALSE
  )[[1]]

  expect_identical(names(result), "age")
  expect_identical(result$age, s$q1)
})


test_that("harmonize_var_names rejects contradictory source mappings", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = c("q1", "q1"),
    var_name_suggested = c("age", "income")
  )

  expect_error(
    harmonize_var_names(list(s), metadata),
    "Contradictory variable mappings"
  )
})


test_that("harmonize_var_names accepts identical repeated mappings", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = c("q1", "q1"),
    var_name_suggested = c("age", "age")
  )

  result <- harmonize_var_names(
    list(s),
    metadata,
    rowids = FALSE
  )[[1]]

  expect_identical(names(result), "age")
  expect_identical(result$age, s$q1)
})


test_that("harmonize_var_names rejects duplicate target names", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30),
      q2 = c(40, 50, 60)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = c("q1", "q2"),
    var_name_suggested = c("age", "age")
  )

  expect_error(
    harmonize_var_names(list(s), metadata),
    "Duplicate target variable names"
  )
})


test_that("harmonize_var_names rejects invalid target names", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  for (target in c(NA_character_, "")) {
    metadata <- data.frame(
      filename = "survey_1.rds",
      var_name_orig = "q1",
      var_name_suggested = target
    )

    expect_error(
      harmonize_var_names(list(s), metadata),
      "Invalid target variable names"
    )
  }
})


test_that("harmonize_var_names preserves source variable order", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30),
      q2 = c(40, 50, 60)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = c("q2", "q1"),
    var_name_suggested = c("income", "age")
  )

  result <- harmonize_var_names(
    list(s),
    metadata,
    rowids = FALSE
  )[[1]]

  expect_identical(names(result), c("age", "income"))
  expect_identical(result$age, s$q1)
  expect_identical(result$income, s$q2)
})


test_that("harmonize_var_names does not modify the source survey", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      q1 = c(10, 20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  original <- s

  metadata <- data.frame(
    filename = "survey_1.rds",
    var_name_orig = "q1",
    var_name_suggested = "age"
  )

  result <- harmonize_var_names(
    list(s),
    metadata,
    rowids = FALSE
  )

  expect_identical(s, original)
  expect_identical(names(result[[1]]), "age")
})
