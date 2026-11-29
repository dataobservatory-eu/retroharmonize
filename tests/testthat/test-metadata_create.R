test_that("Only surveys are accepted", {
  expect_error(
    metadata_survey_create(
      data.frame(
        a = 1:2,
        b = c("b", "C")
      )
    )
  )
})

test_that("Correct values are returned", {
  test_survey <- read_rds(
    file = system.file(
      "examples",
      "ZA7576.rds",
      package = "retroharmonize"
    )
  )

  example_metadata <- metadata_survey_create(
    survey = test_survey
  )

  q_labels <- length(
    labelled::val_labels(test_survey$qd6.12)
  )

  q_na <- length(
    labelled::na_values(test_survey$qd6.12)
  )

  test_value <- example_metadata[
    which(example_metadata$var_name_orig == "qd6.12"),
  ]

  test_value2 <- example_metadata[
    which(example_metadata$var_name_orig == "qg8"),
  ]

  expect_equal(ncol(example_metadata), 12)

  expect_equal(
    example_metadata$var_name_orig[1],
    "rowid"
  )

  expect_equal(
    unique(example_metadata$filename),
    "ZA7576.rds"
  )

  expect_equal(
    as.character(unlist(example_metadata$na_labels[2])),
    NA_character_
  )

  expect_equal(
    example_metadata$var_label_orig[1],
    "unique_identifier_in_za_7576"
  )

  expect_equal(
    length(test_value$na_labels),
    q_na
  )

  expect_equal(
    test_value$n_valid_labels,
    q_labels - q_na
  )

  expect_equal(
    c(
      length(test_value2$labels[[1]]),
      length(test_value2$valid_labels[[1]]),
      length(test_value2$na_labels[[1]])
    ),
    c(8, 6, 2)
  )
})

test_that("Correct values are returned from multiple surveys", {
  examples_dir <- system.file(
    "examples",
    package = "retroharmonize"
  )

  my_rds_files <- dir(examples_dir)[grepl(
    "\\.rds$",
    dir(examples_dir)
  )]

  example_surveys <- read_surveys(
    file.path(examples_dir, my_rds_files)
  )

  metadata_multiple_surveys <- metadata_create(
    example_surveys
  )

  expect_equal(
    metadata_multiple_surveys$var_name_orig[1],
    "rowid"
  )
})


test_that("metadata_survey_create works without labelled variables", {
  plain_df <- data.frame(
    rowid = 1:3,
    age = c(20, 30, 40)
  )

  plain_survey <- survey(
    plain_df,
    id = "plain"
  )

  result <- metadata_survey_create(
    plain_survey
  )

  expect_true(
    is.data.frame(result)
  )

  expect_equal(
    nrow(result),
    2
  )
})


test_that("metadata_survey_create handles empty surveys", {
  empty_survey <- survey(
    data.frame(),
    id = "empty"
  )

  result <- metadata_survey_create(
    empty_survey
  )

  expect_true(
    is.data.frame(result)
  )

  expect_equal(
    nrow(result),
    1
  )
})


test_that("metadata_survey_create handles missing filename", {
  test_survey <- read_rds(
    system.file(
      "examples",
      "ZA7576.rds",
      package = "retroharmonize"
    )
  )

  attr(test_survey, "filename") <- NULL

  result <- metadata_survey_create(
    test_survey
  )

  expect_equal(
    unique(result$filename),
    "unknown"
  )
})


test_that("metadata_survey_create supports survey_df objects", {
  s <- survey_df(
    tibble::tibble(
      rowid = c("1", "2"),
      q1 = haven::labelled(
        c(1, 2),
        labels = c(Yes = 1, No = 2)
      )
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  result <- metadata_survey_create(s)

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), ncol(s))
  expect_equal(unique(result$id), "survey_1")
  expect_equal(unique(result$filename), "survey_1.rds")
})


test_that("metadata_survey_create handles missing identifiers", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      age = c(20, 30, 40)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  attr(s, "id") <- NULL

  result <- metadata_survey_create(s)

  expect_equal(unique(result$id), "missing")
})


test_that("metadata preserves variable label alignment", {
  s <- survey(
    tibble::tibble(
      rowid = 1:3,
      age = haven::labelled(
        c(20, 30, 40),
        label = "Age"
      ),
      income = c(100, 200, 300),
      education = haven::labelled(
        c(1, 2, 3),
        label = "Education"
      )
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- metadata_survey_create(s)

  expect_equal(
    result$var_label_orig[
      match(
        c("age", "income", "education"),
        result$var_name_orig
      )
    ],
    c("age", "", "education")
  )
})


test_that("metadata distinguishes valid and missing value labels", {
  s <- survey(
    tibble::tibble(
      rowid = 1:3,
      q1 = haven::labelled_spss(
        c(1, 2, 99),
        labels = c(
          Yes = 1,
          No = 2,
          Refused = 99
        ),
        na_values = 99
      )
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- metadata_survey_create(s)
  q1 <- result[result$var_name_orig == "q1", ]

  expect_equal(
    q1$labels[[1]],
    c(Yes = 1, No = 2, Refused = 99)
  )

  expect_equal(
    q1$valid_labels[[1]],
    c(Yes = 1, No = 2)
  )

  expect_equal(
    q1$na_labels[[1]],
    c(Refused = 99)
  )

  expect_equal(q1$n_labels, 3)
  expect_equal(q1$n_valid_labels, 2)
  expect_equal(q1$n_na_labels, 1)
})


test_that("metadata recognizes labels within missing ranges", {
  s <- survey(
    tibble::tibble(
      rowid = 1:4,
      q1 = haven::labelled_spss(
        c(1, 2, 98, 99),
        labels = c(
          Yes = 1,
          No = 2,
          Unknown = 98,
          Refused = 99
        ),
        na_range = c(97, 99)
      )
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- metadata_survey_create(s)
  q1 <- result[result$var_name_orig == "q1", ]

  expect_equal(
    q1$valid_labels[[1]],
    c(Yes = 1, No = 2)
  )

  expect_equal(
    q1$na_labels[[1]],
    c(Unknown = 98, Refused = 99)
  )

  expect_equal(
    q1$na_range[[1]],
    c(97, 99)
  )

  expect_equal(q1$n_labels, 4)
  expect_equal(q1$n_valid_labels, 2)
  expect_equal(q1$n_na_labels, 2)
})

test_that("metadata preserves character-coded value labels", {
  s <- survey(
    tibble::tibble(
      rowid = 1:3,
      region = haven::labelled(
        c("01", "001", "02"),
        labels = c(
          North = "01",
          South = "001",
          West = "02"
        )
      )
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- metadata_survey_create(s)
  region <- result[result$var_name_orig == "region", ]

  expect_identical(
    region$labels[[1]],
    c(
      North = "01",
      South = "001",
      West = "02"
    )
  )

  expect_equal(region$n_labels, 3)
  expect_equal(region$n_valid_labels, 3)
  expect_equal(region$n_na_labels, 0)
})

test_that("metadata uses consistent list columns", {
  s <- survey(
    data.frame(
      rowid = 1:3,
      age = c(20, 30, 40)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  result <- metadata_survey_create(s)

  expect_true(is.list(result$labels))
  expect_true(is.list(result$valid_labels))
  expect_true(is.list(result$na_labels))
  expect_true(is.list(result$na_range))

  expect_equal(result$n_labels, c(0, 0))
  expect_equal(result$n_valid_labels, c(0, 0))
  expect_equal(result$n_na_labels, c(0, 0))
})


test_that("metadata_create supports mixed survey classes", {
  s1 <- survey(
    data.frame(
      rowid = c("1", "2"),
      age = c(20, 30)
    ),
    id = "survey_1",
    filename = "survey_1.rds"
  )

  s2 <- survey_df(
    tibble::tibble(
      rowid = c("1", "2"),
      age = c(40, 50)
    ),
    identifier = "survey_2",
    filename = "survey_2.rds"
  )

  result <- metadata_create(list(s1, s2))

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), ncol(s1) + ncol(s2))

  expect_setequal(
    unique(result$id),
    c("survey_1", "survey_2")
  )
})

test_that("metadata_survey_create accepts survey file paths", {
  path <- system.file(
    "examples",
    "ZA7576.rds",
    package = "retroharmonize"
  )

  expect_warning(
    result <- metadata_survey_create(path)
  )

  expect_s3_class(result, "data.frame")
  expect_equal(unique(result$filename), "ZA7576.rds")
})
