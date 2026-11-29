test_that("Crosswalk preserves independent survey observations", {
  s1 <- survey_df(
    x = tibble::tibble(
      rowid = c("1", "2"),
      q1 = c(10, 20)
    ),
    identifier = "survey_1",
    filename = "survey_1.rds"
  )
  
  s2 <- survey_df(
    x = tibble::tibble(
      rowid = c("1", "2"),
      q1 = c(10, 20)
    ),
    identifier = "survey_2",
    filename = "survey_2.rds"
  )
  
  cw <- data.frame(
    id = c("survey_1", "survey_2"),
    var_name_orig = c("q1", "q1"),
    var_name_target = c("q1", "q1")
  )
  
  result <- crosswalk(
    survey_list = list(s1, s2),
    crosswalk_table = cw
  )
  
  expect_equal(nrow(result), 4L)
  expect_equal(sum(result$id == "survey_1"), 2L)
  expect_equal(sum(result$id == "survey_2"), 2L)
  expect_equal(sort(result$q1), c(10, 10, 20, 20))
})