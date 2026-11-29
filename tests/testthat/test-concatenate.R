test_that("concatenate() preserves labelled class", {
  v1 <- haven::labelled_spss(
    x = c(1, 2),
    labels = c(YES = 1, NO = 2),
    na_values = 9,
    label = "Example"
  )

  v2 <- haven::labelled_spss(
    x = c(2, 1),
    labels = c(YES = 1, NO = 2),
    na_values = 9,
    label = "Example"
  )

  result <- concatenate(v1, v2)

  expect_true(
    haven::is.labelled(result)
  )

  expect_true(
    inherits(result, "haven_labelled_spss")
  )
})


test_that("concatenate() preserves labels", {
  v1 <- haven::labelled_spss(
    x = c(1, 2),
    labels = c(YES = 1, NO = 2),
    na_values = 9,
    label = "Example"
  )

  v2 <- haven::labelled_spss(
    x = c(2, 1),
    labels = c(YES = 1, NO = 2),
    na_values = 9,
    label = "Example"
  )

  result <- concatenate(v1, v2)

  expect_equal(
    labelled::val_labels(result),
    c(YES = 1, NO = 2)
  )

  expect_equal(
    labelled::var_label(result),
    "Example"
  )
})


test_that("concatenate() concatenates values", {
  v1 <- haven::labelled_spss(
    x = c(1, 2),
    labels = c(YES = 1, NO = 2),
    na_values = 9
  )

  v2 <- haven::labelled_spss(
    x = c(2, 1),
    labels = c(YES = 1, NO = 2),
    na_values = 9
  )

  result <- concatenate(v1, v2)

  expect_equal(
    as.vector(result),
    c(1, 2, 2, 1)
  )
})


test_that("concatenate rejects incompatible value labels", {
  v1 <- haven::labelled_spss(
    x = c(1, 2),
    labels = c(YES = 1, NO = 2),
    na_values = 9
  )

  v2 <- haven::labelled_spss(
    x = c(1, 2),
    labels = c("TRUE" = 1, "FALSE" = 2),
    na_values = 9
  )

  expect_error(concatenate(v1, v2))
})


test_that("concatenate rejects swapped code-label mappings", {
  x <- haven::labelled_spss(
    c(1, 2),
    labels = c(YES = 1, NO = 2)
  )

  y <- haven::labelled_spss(
    c(1, 2),
    labels = c(YES = 2, NO = 1)
  )

  expect_error(concatenate(x, y))
})


test_that("concatenate accepts reordered equivalent labels", {
  x <- haven::labelled_spss(
    c(1, 2),
    labels = c(YES = 1, NO = 2)
  )

  y <- haven::labelled_spss(
    c(2, 1),
    labels = c(NO = 2, YES = 1)
  )

  result <- concatenate(x, y)

  expect_equal(
    labelled::val_labels(result),
    labelled::val_labels(x)
  )

  expect_identical(
    vctrs::vec_data(result),
    c(1, 2, 2, 1)
  )
})


test_that("concatenate rejects different value codes", {
  x <- haven::labelled_spss(
    c(1, 2),
    labels = c(YES = 1, NO = 2)
  )

  y <- haven::labelled_spss(
    c(3, 4),
    labels = c(YES = 3, NO = 4)
  )

  expect_error(concatenate(x, y))
})


test_that("concatenate preserves missing value definitions", {
  x <- haven::labelled_spss(
    c(1, 2, 99),
    labels = c(YES = 1, NO = 2, MISSING = 99),
    na_values = 99
  )

  y <- x

  result <- concatenate(x, y)

  expect_equal(labelled::na_values(result), 99)

  expect_identical(
    vctrs::vec_data(result),
    c(1, 2, 99, 1, 2, 99)
  )
})


test_that("concatenate preserves missing value ranges", {
  x <- haven::labelled_spss(
    c(1, 2, 98),
    labels = c(YES = 1, NO = 2),
    na_range = c(97, 99)
  )

  result <- concatenate(x, x)

  expect_equal(
    labelled::na_range(result),
    c(97, 99)
  )
})


test_that("concatenate rejects incompatible missing values", {
  x <- haven::labelled_spss(
    c(1, 2),
    na_values = 98
  )

  y <- haven::labelled_spss(
    c(1, 2),
    na_values = 99
  )

  expect_error(concatenate(x, y))
})


test_that("concatenate rejects missing value sets of different sizes", {
  x <- haven::labelled_spss(
    c(1, 2),
    na_values = 99
  )

  y <- haven::labelled_spss(
    c(1, 2),
    na_values = c(98, 99)
  )

  expect_error(concatenate(x, y))
})


test_that("concatenate accepts reordered missing value sets", {
  x <- haven::labelled_spss(
    c(1, 2),
    na_values = c(98, 99)
  )

  y <- haven::labelled_spss(
    c(1, 2),
    na_values = c(99, 98)
  )

  result <- concatenate(x, y)

  expect_setequal(
    labelled::na_values(result),
    c(98, 99)
  )
})


test_that("concatenate rejects incompatible missing ranges", {
  x <- haven::labelled_spss(
    c(1, 2),
    na_range = c(97, 99)
  )

  y <- haven::labelled_spss(
    c(1, 2),
    na_range = c(98, 99)
  )

  expect_error(concatenate(x, y))
})


test_that("concatenate preserves ordinary missing observations", {
  x <- haven::labelled_spss(
    c(1, NA_real_),
    labels = c(YES = 1, NO = 2)
  )

  result <- concatenate(x, x)

  expect_identical(
    vctrs::vec_data(result),
    c(1, NA_real_, 1, NA_real_)
  )
})


test_that("concatenate warns and retains the first variable label", {
  x <- haven::labelled_spss(
    c(1, 2),
    label = "First question"
  )

  y <- haven::labelled_spss(
    c(1, 2),
    label = "Second question"
  )

  expect_warning(
    result <- concatenate(x, y),
    "variable labels"
  )

  expect_equal(
    labelled::var_label(result),
    "First question"
  )
})


test_that("concatenate retains the available variable label", {
  x <- haven::labelled_spss(c(1, 2))

  y <- haven::labelled_spss(
    c(1, 2),
    label = "Question"
  )

  expect_warning(result_xy <- concatenate(x, y))
  expect_warning(result_yx <- concatenate(y, x))

  expect_equal(
    labelled::var_label(result_xy),
    "Question"
  )

  expect_equal(
    labelled::var_label(result_yx),
    "Question"
  )
})


test_that("concatenate rejects unlabelled input", {
  x <- haven::labelled_spss(
    c(1, 2),
    labels = c(YES = 1, NO = 2)
  )

  expect_error(concatenate(x, c(1, 2)))
  expect_error(concatenate(c(1, 2), x))
})


test_that("concatenate accepts compatible ordinary labelled vectors", {
  x <- haven::labelled(
    c(1, 2),
    labels = c(YES = 1, NO = 2)
  )

  result <- concatenate(x, x)

  expect_s3_class(result, "haven_labelled")

  expect_identical(
    vctrs::vec_data(result),
    c(1, 2, 1, 2)
  )
})


test_that("concatenate preserves character-coded values", {
  x <- haven::labelled_spss(
    c("01", "001"),
    labels = c(YES = "01", NO = "001")
  )

  result <- concatenate(x, x)

  expect_identical(
    vctrs::vec_data(result),
    c("01", "001", "01", "001")
  )

  expect_equal(
    labelled::val_labels(result),
    labelled::val_labels(x)
  )
})

test_that("concatenate preserves survey identifiers", {
  x <- labelled_spss_survey(
    x = c(1, 2),
    labels = c(YES = 1, NO = 2),
    id = "s1",
    name_orig = "q1"
  )

  y <- labelled_spss_survey(
    x = c(2, 1),
    labels = c(YES = 1, NO = 2),
    id = "s2",
    name_orig = "q2"
  )

  result <- concatenate(x, y)

  expect_s3_class(
    result,
    "retroharmonize_labelled_spss_survey"
  )

  expect_equal(
    attr(result, "id"),
    c("s1", "s2")
  )

  expect_equal(attr(result, "s1_name"), "q1")
  expect_equal(attr(result, "s2_name"), "q2")

  expect_identical(
    vctrs::vec_data(result),
    c(1, 2, 2, 1)
  )
})

test_that("concatenate rejects asymmetric value label definitions", {
  x <- haven::labelled_spss(
    c(1, 2),
    labels = c(YES = 1, NO = 2)
  )

  y <- haven::labelled_spss(c(1, 2))

  expect_error(
    concatenate(x, y),
    "The value code-label mappings must be equal.",
    fixed = TRUE
  )

  expect_error(
    concatenate(y, x),
    "The value code-label mappings must be equal.",
    fixed = TRUE
  )
})
