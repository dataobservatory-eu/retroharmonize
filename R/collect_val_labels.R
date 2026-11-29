#' Collect value labels from survey metadata
#'
#' Extract unique valid or user-defined missing value labels
#' from survey metadata.
#'
#' @details
#' `collect_val_labels()` collects labels from the `valid_labels`
#' column of the metadata.
#'
#' `collect_na_labels()` collects labels from the `na_labels`
#' column of the metadata.
#'
#' Duplicate labels are removed, preserving their first occurrence.
#'
#' @param metadata A metadata data frame created by
#'   [metadata_create()].
#'
#' @return A character vector of unique value labels.
#'   If no labels are found, an empty character vector is returned.
#'
#' @family harmonization functions
#' @export
#'
#' @examples
#' test_survey <- read_rds(
#'   file = system.file(
#'     "examples",
#'     "ZA7576.rds",
#'     package = "retroharmonize"
#'   ),
#'   id = "test"
#' )
#'
#' example_metadata <- metadata_create(survey_list = test_survey)
#'
#' collect_val_labels(metadata = example_metadata)
#' collect_na_labels(metadata = example_metadata)
collect_val_labels <- function(metadata) {
  labels <- lapply(metadata$valid_labels, function(x) {
    names(unlist(x))
  })

  unique(as.character(unlist(labels)))
}


#' @rdname collect_val_labels
#' @export
collect_na_labels <- function(metadata) {
  labels <- lapply(metadata$na_labels, function(x) {
    names(unlist(x))
  })

  unique(as.character(unlist(labels)))
}
