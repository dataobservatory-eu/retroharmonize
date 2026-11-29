#' Subset a survey in memory
#'
#' Retain selected survey variables while preserving survey
#' metadata, observation values and variable attributes.
#'
#' @inheritParams subset_surveys
#' @param this_survey A survey or survey_df object.
#'
#' @return A subsetted survey object or an exported filename.
#'
#' @keywords internal
#' @noRd
subset_survey_memory <- function(this_survey,
                                 subset_vars,
                                 subset_name = "subset",
                                 export_path = NULL,
                                 rowid = "rowid") {
  survey_attributes <- attributes(this_survey)

  if (is.null(subset_vars)) {
    subset_vars <- names(this_survey)
  }

  subset_vars <- unique(c(rowid, subset_vars))

  subset_survey <- dplyr::select(
    this_survey,
    dplyr::any_of(subset_vars)
  )

  # Restore non-structural survey attributes.
  metadata_names <- setdiff(
    names(survey_attributes),
    c("names", "row.names", "class")
  )

  for (attribute_name in metadata_names) {
    attr(subset_survey, attribute_name) <-
      survey_attributes[[attribute_name]]
  }

  class(subset_survey) <- class(this_survey)

  attr(subset_survey, "subset_size") <- as.numeric(
    object.size(tibble::as_tibble(subset_survey))
  )

  original_filename <- attr(
    this_survey,
    "filename",
    exact = TRUE
  )

  subset_filename <- paste0(
    fs::path_ext_remove(original_filename),
    "_",
    subset_name,
    ".",
    fs::path_ext(original_filename)
  )

  attr(subset_survey, "filename") <- subset_filename

  if (is.null(export_path)) {
    return(subset_survey)
  }

  save_filename <- paste0(
    fs::path_ext_remove(basename(subset_filename)),
    ".rds"
  )

  attr(subset_survey, "filename") <- save_filename

  message("Saving ", save_filename)

  saveRDS(
    object = subset_survey,
    file = file.path(export_path, save_filename),
    version = 2
  )

  save_filename
}
