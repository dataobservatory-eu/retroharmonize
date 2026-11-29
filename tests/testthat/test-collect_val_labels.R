test_that("value label collection works with survey metadata", {
  test_survey <- read_rds(
    file = system.file(
      "examples",
      "ZA7576.rds",
      package = "retroharmonize"
    ),
    id = "test"
  )

  example_metadata <- metadata_create(survey_list = test_survey)
  trust_media_metadata <- example_metadata[27, ]

  expect_equal(
    collect_val_labels(metadata = trust_media_metadata),
    c("Tend to trust", "Tend not to trust", "DK")
  )

  expect_equal(
    collect_na_labels(metadata = trust_media_metadata),
    "Inap. (not CY-TCC in isocntry)"
  )
})


test_that("collect_val_labels returns unique valid labels", {
  metadata <- tibble::tibble(
    valid_labels = list(
      c("Yes" = 1, "No" = 2),
      c("No" = 0, "Yes" = 1, "Maybe" = 3)
    )
  )

  expect_identical(
    collect_val_labels(metadata),
    c("Yes", "No", "Maybe")
  )
})


test_that("collect_na_labels returns unique missing value labels", {
  metadata <- tibble::tibble(
    na_labels = list(
      c("Missing" = 9),
      c("Missing" = 99, "Refused" = 98)
    )
  )

  expect_identical(
    collect_na_labels(metadata),
    c("Missing", "Refused")
  )
})


test_that("label collection handles unlabelled variables", {
  metadata <- tibble::tibble(
    valid_labels = list(NA_character_),
    na_labels = list(NA_character_)
  )

  expect_identical(collect_val_labels(metadata), character(0))
  expect_identical(collect_na_labels(metadata), character(0))
})


test_that("label collection handles empty metadata", {
  metadata <- tibble::tibble(
    valid_labels = list(),
    na_labels = list()
  )

  expect_identical(collect_val_labels(metadata), character(0))
  expect_identical(collect_na_labels(metadata), character(0))
})


test_that("label collection supports character value codes", {
  metadata <- tibble::tibble(
    valid_labels = list(
      c("Region A" = "01", "Region B" = "001")
    ),
    na_labels = list(
      c("Unknown" = "99")
    )
  )

  expect_identical(
    collect_val_labels(metadata),
    c("Region A", "Region B")
  )

  expect_identical(collect_na_labels(metadata), "Unknown")
})
