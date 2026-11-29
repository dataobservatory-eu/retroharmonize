test_that("as_labelled_spss_survey converts labelled_spss correctly", {
  x <- haven::labelled_spss(
    x = c(1, 2, 9),
    labels = c(yes = 1, no = 2, dk = 9),
    na_values = 9,
    label = "Question"
  )

  result <- as_labelled_spss_survey(x, id = "za001")

  expect_s3_class(
    result,
    "retroharmonize_labelled_spss_survey"
  )

  expect_equal(
    labelled::val_labels(result),
    c(yes = 1, no = 2, dk = 9)
  )

  expect_equal(
    labelled::na_values(result),
    9
  )

  expect_equal(
    attr(result, "label"),
    "Question"
  )

  expect_equal(
    attr(result, "id"),
    "za001"
  )

  expect_identical(
    vctrs::vec_data(result),
    vctrs::vec_data(x)
  )
})

test_that("as_labelled_spss_survey converts haven_labelled correctly", {
  x <- labelled::labelled(
    c(1, 2, 1),
    labels = c(yes = 1, no = 2)
  )

  result <- as_labelled_spss_survey(x, id = "survey_a")

  expect_s3_class(
    result,
    "retroharmonize_labelled_spss_survey"
  )

  expect_equal(
    labelled::val_labels(result),
    c(yes = 1, no = 2)
  )

  expect_equal(
    attr(result, "id"),
    "survey_a"
  )

  expect_identical(
    vctrs::vec_data(result),
    vctrs::vec_data(x)
  )
})

test_that("as_labelled_spss_survey stores original object name", {
  my_variable <- haven::labelled_spss(
    x = c(1, 2),
    labels = c(yes = 1, no = 2)
  )

  result <- as_labelled_spss_survey(
    my_variable,
    id = "s1"
  )

  expect_equal(
    attr(result, "s1_name"),
    "my_variable"
  )
})

test_that("as_labelled_spss_survey errors on non-labelled input", {
  expect_error(
    as_labelled_spss_survey(
      c(1, 2, 3),
      id = "bad"
    ),
    "should be a haven_labelled"
  )
})

test_that("as_labelled_spss_survey preserves missing value ranges", {
  x <- haven::labelled_spss(
    x = c(1, 2, 97, 98, 99),
    labels = c(yes = 1, no = 2, missing = 99),
    na_range = c(97, 99)
  )

  result <- as_labelled_spss_survey(x, id = "s1")

  expect_identical(
    labelled::na_range(result),
    c(97, 99)
  )

  expect_identical(
    vctrs::vec_data(result),
    vctrs::vec_data(x)
  )
})


test_that("as_labelled_spss_survey preserves character codes", {
  x <- haven::labelled(
    x = c("01", "001", "01"),
    labels = c(yes = "01", no = "001"),
    label = "Question"
  )

  result <- as_labelled_spss_survey(x, id = "s1")

  expect_s3_class(
    result,
    "retroharmonize_labelled_spss_survey"
  )

  expect_identical(
    vctrs::vec_data(result),
    c("01", "001", "01")
  )

  expect_identical(
    labelled::val_labels(result),
    labelled::val_labels(x)
  )

  expect_identical(
    labelled::var_label(result),
    "Question"
  )
})

test_that("as_labelled_spss_survey preserves ordinary missing values", {
  x <- haven::labelled_spss(
    x = c(1, NA_real_, 2, 99),
    labels = c(yes = 1, no = 2, missing = 99),
    na_values = 99
  )

  result <- as_labelled_spss_survey(x, id = "s1")

  expect_identical(
    vctrs::vec_data(result),
    c(1, NA_real_, 2, 99)
  )

  expect_identical(
    labelled::na_values(result),
    99
  )
})
