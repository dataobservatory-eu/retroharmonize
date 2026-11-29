test_that("convert_to_labelled_spss converts numeric vectors", {
  x <- c(1, 2, 3)

  result <- convert_to_labelled_spss(x)

  expect_s3_class(result, "haven_labelled_spss")

  expect_identical(
    vctrs::vec_data(result),
    x
  )

  expect_equal(
    labelled::val_labels(result),
    c(inap = 99999)
  )

  expect_equal(
    labelled::na_values(result),
    99999
  )
})


test_that("convert_to_labelled_spss converts character vectors", {
  x <- c("01", "001", "02")

  result <- convert_to_labelled_spss(x)

  expect_s3_class(result, "haven_labelled_spss")

  expect_identical(
    vctrs::vec_data(result),
    x
  )

  expect_equal(
    labelled::val_labels(result),
    c(inap = "inap")
  )

  expect_equal(
    labelled::na_values(result),
    "inap"
  )
})


test_that("convert_to_labelled_spss preserves existing value labels", {
  x <- haven::labelled(
    c(1, 2, 1),
    labels = c(yes = 1, no = 2)
  )

  result <- convert_to_labelled_spss(x)

  expect_equal(
    labelled::val_labels(result),
    c(yes = 1, no = 2, inap = 99999)
  )
})


test_that("convert_to_labelled_spss preserves variable labels", {
  x <- haven::labelled(
    c(1, 2),
    labels = c(yes = 1, no = 2),
    label = "Survey question"
  )

  result <- convert_to_labelled_spss(x)

  expect_identical(
    labelled::var_label(result),
    "Survey question"
  )
})


test_that("convert_to_labelled_spss accepts custom missing codes", {
  x <- c(1, 2, 3)

  result <- convert_to_labelled_spss(
    x,
    na_labels = c(declined = 98, inap = 99)
  )

  expect_equal(
    labelled::val_labels(result),
    c(declined = 98, inap = 99)
  )

  expect_equal(
    unname(labelled::na_values(result)),
    c(98, 99)
  )
})


test_that("convert_to_labelled_spss preserves ordinary NA values", {
  x <- c(1, NA_real_, 2)

  result <- convert_to_labelled_spss(x)

  expect_identical(
    vctrs::vec_data(result),
    x
  )
})


test_that("convert_to_labelled_spss rejects observed code collisions", {
  expect_error(
    convert_to_labelled_spss(c(1, 2, 99999))
  )
})


test_that("convert_to_labelled_spss rejects existing label collisions", {
  x <- haven::labelled(
    c(1, 2),
    labels = c(yes = 1, no = 2, other = 99999)
  )

  expect_error(convert_to_labelled_spss(x))
})


test_that("convert_to_labelled_spss preserves existing missing codes", {
  x <- haven::labelled_spss(
    c(1, 2, 98),
    labels = c(yes = 1, no = 2, declined = 98),
    na_values = 98
  )

  result <- convert_to_labelled_spss(x)

  expect_setequal(
    labelled::na_values(result),
    c(98, 99999)
  )
})


test_that("convert_to_labelled_spss preserves missing value ranges", {
  x <- haven::labelled_spss(
    c(1, 2, 98),
    labels = c(yes = 1, no = 2),
    na_range = c(97, 99)
  )

  result <- convert_to_labelled_spss(x)

  expect_equal(
    labelled::na_range(result),
    c(97, 99)
  )
})


test_that("convert_to_labelled_spss rejects unsupported input", {
  expect_error(
    convert_to_labelled_spss(list(1, 2))
  )
})
