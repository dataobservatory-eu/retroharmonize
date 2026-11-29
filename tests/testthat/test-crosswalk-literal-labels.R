test_that("Crosswalks correctly match labels containing plus signs", {
  x <- labelled_spss_survey(
    x = c(1, 2, 1),
    labels = c("18+" = 1, "Under 18" = 2),
    id = "survey_1",
    name_orig = "q1"
  )

  s <- survey_df(
    x = tibble::tibble(
      rowid = paste0("survey_1_", seq_along(x)),
      q1 = x
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  cw <- data.frame(
    id = "survey_1",
    var_name_orig = "q1",
    var_name_target = "q1",
    val_label_orig = c("18+", "Under 18"),
    val_label_target = c("adult", "minor"),
    val_numeric_orig = c(1, 2),
    val_numeric_target = c(10, 20)
  )

  result <- crosswalk_surveys(
    crosswalk_table = cw,
    survey_list = list(s)
  )

  expect_equal(
    vctrs::vec_data(result[[1]]$q1),
    c(10, 20, 10)
  )
})


test_that("Crosswalks distinguish labels containing parentheses", {
  x <- labelled_spss_survey(
    x = c(1, 2, 1),
    labels = c(
      "Other (specify)" = 1,
      "Other specify" = 2
    ),
    id = "survey_1",
    name_orig = "q1"
  )

  s <- survey_df(
    x = tibble::tibble(
      rowid = paste0("survey_1_", seq_along(x)),
      q1 = x
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  cw <- data.frame(
    id = "survey_1",
    var_name_orig = "q1",
    var_name_target = "q1",
    val_label_orig = c("Other (specify)", "Other specify"),
    val_label_target = c("specified", "unspecified"),
    val_numeric_orig = c(1, 2),
    val_numeric_target = c(10, 20)
  )

  result <- crosswalk_surveys(
    crosswalk_table = cw,
    survey_list = list(s)
  )

  expect_equal(
    vctrs::vec_data(result[[1]]$q1),
    c(10, 20, 10)
  )
})


test_that("Crosswalks correctly match ordinary labels", {
  x <- labelled_spss_survey(
    x = c(1, 2, 1),
    labels = c("Yes" = 1, "No" = 2),
    id = "survey_1",
    name_orig = "q1"
  )

  s <- survey_df(
    x = tibble::tibble(
      rowid = paste0("survey_1_", seq_along(x)),
      q1 = x
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )

  cw <- data.frame(
    id = "survey_1",
    var_name_orig = "q1",
    var_name_target = "q1",
    val_label_orig = c("Yes", "No"),
    val_label_target = c("agree", "disagree"),
    val_numeric_orig = c(1, 2),
    val_numeric_target = c(10, 20)
  )

  result <- crosswalk_surveys(
    crosswalk_table = cw,
    survey_list = list(s)
  )

  expect_equal(
    vctrs::vec_data(result[[1]]$q1),
    c(10, 20, 10)
  )
})
