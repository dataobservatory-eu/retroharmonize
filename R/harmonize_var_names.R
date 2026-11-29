#' Harmonize variable names across surveys
#'
#' Rename and optionally subset variables across survey
#' datasets using a metadata crosswalk table.
#'
#' @details
#' Harmonization rules are matched to surveys by filename.
#' Only variables included in the metadata table are retained.
#' The original variable order, observation values, variable
#' attributes and survey-level metadata are preserved.
#'
#' Identical repeated mappings are accepted. Contradictory
#' mappings, duplicate target names and missing or empty
#' target names are rejected.
#'
#' If metadata are unavailable for a survey, a warning is
#' issued and a survey with no variables is returned.
#'
#' @param survey_list A list of objects of class [survey()]
#'   or [survey_df()], typically imported with [read_surveys()].
#' @param metadata A data frame containing harmonization rules,
#'   typically derived from [metadata_create()].
#' @param old Name of the metadata column containing the
#'   original variable names.
#' @param new Name of the metadata column containing the
#'   harmonized variable names.
#' @param rowids Reserved for backward compatibility.
#'   Row identifier variables are renamed only when explicitly
#'   specified in the metadata table.
#'
#' @return A list of surveys with harmonized variable names.
#'
#' @family harmonization functions
#' @seealso [metadata_create()], [crosswalk()]
#'
#' @examples
#' examples_dir <- system.file(
#'   "examples",
#'   package = "retroharmonize"
#' )
#'
#' survey_files <- list.files(
#'   examples_dir,
#'   pattern = "\\.rds$",
#'   full.names = TRUE
#' )
#'
#' example_surveys <- read_surveys(survey_files)
#'
#' metadata <- metadata_create(example_surveys)
#'
#' metadata$var_name_suggested <- metadata$var_name_orig
#'
#' metadata$var_name_suggested[
#'   metadata$var_name_orig == "rowid"
#' ] <- "uniqid"
#'
#' harmonized_surveys <- harmonize_var_names(
#'   survey_list = example_surveys,
#'   metadata = metadata
#' )
#'
#' harmonized_surveys[[1]]
#'
#' @export
harmonize_var_names <- function(survey_list,
                                metadata,
                                old = "var_name_orig",
                                new = "var_name_suggested",
                                rowids = TRUE) {
  validate_survey_list(survey_list)

  if (is.survey(survey_list)) {
    survey_list <- list(survey_list)
  }

  if (!is.data.frame(metadata)) {
    stop(
      "'metadata' must be a data frame.",
      call. = FALSE
    )
  }

  required_columns <- c(old, new, "filename")

  if (!all(required_columns %in% names(metadata))) {
    stop(
      paste0(
        "Required metadata columns: ",
        paste(required_columns, collapse = ", "),
        "."
      ),
      call. = FALSE
    )
  }

  metadata <- unique(data.frame(
    filename = as.character(metadata[["filename"]]),
    var_name_orig = as.character(metadata[[old]]),
    var_name_suggested = as.character(metadata[[new]]),
    stringsAsFactors = FALSE
  ))

  rename_this_survey <- function(this_survey) {
    filename <- attr(
      this_survey,
      "filename",
      exact = TRUE
    )

    this_metadata <- metadata[
      which(metadata$filename == filename), ,
      drop = FALSE
    ]

    if (nrow(this_metadata) == 0L) {
      warning(
        paste0(
          "The metadata of ", filename,
          " cannot be found."
        ),
        call. = FALSE
      )
    }

    source_names <- names(this_survey)

    this_metadata <- this_metadata[
      this_metadata$var_name_orig %in% source_names, ,
      drop = FALSE
    ]

    if (anyDuplicated(this_metadata$var_name_orig)) {
      stop(
        paste0(
          "Contradictory variable mappings in ",
          filename, "."
        ),
        call. = FALSE
      )
    }

    target_names <- this_metadata$var_name_suggested

    if (anyNA(target_names) ||
      any(!nzchar(trimws(target_names)))) {
      stop(
        paste0(
          "Invalid target variable names in ",
          filename, "."
        ),
        call. = FALSE
      )
    }

    if (anyDuplicated(target_names)) {
      stop(
        paste0(
          "Duplicate target variable names in ",
          filename, "."
        ),
        call. = FALSE
      )
    }

    selected_names <- source_names[
      source_names %in% this_metadata$var_name_orig
    ]

    target_names <- this_metadata$var_name_suggested[
      match(
        selected_names,
        this_metadata$var_name_orig
      )
    ]

    result <- dplyr::select(
      this_survey,
      tidyselect::all_of(selected_names)
    )

    names(result) <- target_names

    survey_attributes <- attributes(this_survey)

    metadata_attributes <- setdiff(
      names(survey_attributes),
      c("names", "row.names", "class")
    )

    for (attribute_name in metadata_attributes) {
      attr(result, attribute_name) <-
        survey_attributes[[attribute_name]]
    }

    class(result) <- class(this_survey)

    result
  }

  lapply(survey_list, rename_this_survey)
}
