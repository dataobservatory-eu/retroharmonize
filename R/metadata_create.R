#' Create metadata tables from survey datasets
#'
#' Extract variable-level metadata from one or more survey
#' datasets supplied as survey objects or survey files.
#'
#' Metadata include variable names, normalized variable labels,
#' imported classes, value labels, user-defined missing values
#' and missing value ranges.
#'
#' @param survey_list A survey object or a list of objects of
#'   class [survey()] or [survey_df()].
#' @param survey_paths Optional character vector containing
#'   paths to survey files.
#' @param .f Import function used to read survey files.
#'   When NULL, the import function is inferred from the
#'   file extension.
#'
#' @return A data frame containing variable-level metadata.
#'   Value labels and missing value definitions are stored
#'   in list columns.
#'
#' @details
#' When both `survey_list` and `survey_paths` are supplied,
#' `survey_list` takes precedence.
#'
#' @examples
#' examples_dir <- system.file(
#'   "examples",
#'   package = "retroharmonize"
#' )
#'
#' survey_paths <- list.files(
#'   examples_dir,
#'   pattern = "\\.rds$",
#'   full.names = TRUE
#' )
#'
#' metadata_create(survey_paths = survey_paths)
#'
#' @family metadata functions
#' @seealso [metadata_survey_create()],
#'   [create_variable_catalog()]
#' @export
metadata_create <- function(survey_list = NULL,
                            survey_paths = NULL,
                            .f = NULL) {
  if (!is.null(survey_list)) {
    validate_survey_list(survey_list)

    if (is.survey(survey_list)) {
      survey_list <- list(survey_list)
    }

    metadata_list <- lapply(
      survey_list,
      metadata_survey_create
    )
  } else if (!is.null(survey_paths)) {
    validate_survey_files(survey_paths)

    metadata_list <- lapply(
      survey_paths,
      function(path) {
        s <- read_survey(path, .f)
        message("Read: ", path)
        metadata_survey_create(s)
      }
    )
  } else {
    stop(
      "Either 'survey_list' or 'survey_paths' must be supplied.",
      call. = FALSE
    )
  }

  dplyr::bind_rows(metadata_list) %>%
    as.data.frame()
}

#' @rdname metadata_create
#' @details
#' `metadata_waves_create()` is deprecated.
#' Use `metadata_create()` instead.
metadata_waves_create <- function(survey_list) {
  .Deprecated("metadata_create")

  metadata_create(survey_list = survey_list)
}


#' Create variable-level metadata from a survey dataset
#'
#' Extract variable-level metadata from a survey dataset.
#' Preserve the original value code-label associations and
#' distinguish valid labels from user-defined missing labels.
#'
#' @param survey An object of class [survey()] or
#'   [survey_df()].
#'
#' @details
#' Variable labels are normalized with
#' `var_label_normalize()`.
#'
#' Value labels are classified as missing when their codes
#' occur among the user-defined missing values or within
#' the inclusive user-defined missing value range.
#'
#' Missing metadata are represented by NA values.
#' Value label and missing range columns are always list
#' columns, including for surveys without labelled variables.
#'
#' For backward compatibility, lists of surveys and character
#' vectors of survey paths are delegated to [metadata_create()].
#'
#' @return A nested data frame containing:
#'
#' \describe{
#'   \item{filename}{Original survey file name.}
#'   \item{id}{Survey identifier.}
#'   \item{var_name_orig}{Original variable name.}
#'   \item{class_orig}{First imported variable class.}
#'   \item{var_label_orig}{Normalized variable label.}
#'   \item{labels}{List column of value labels.}
#'   \item{valid_labels}{List column of valid value labels.}
#'   \item{na_labels}{List column of missing value labels.}
#'   \item{na_range}{List column of missing value ranges.}
#'   \item{n_labels}{Number of labelled categories.}
#'   \item{n_valid_labels}{Number of valid labelled categories.}
#'   \item{n_na_labels}{Number of missing labelled categories.}
#' }
#'
#' @examples
#' metadata_survey_create(
#'   read_rds(
#'     system.file(
#'       "examples",
#'       "ZA7576.rds",
#'       package = "retroharmonize"
#'     )
#'   )
#' )
#'
#' @family metadata functions
#' @seealso [metadata_create()], [create_variable_catalog()]
#' @export
metadata_survey_create <- function(survey) {
  if (is.character(survey)) {
    warning(
      paste0(
        "Interpreting 'survey' as survey file paths. ",
        "See ?metadata_create."
      ),
      call. = FALSE
    )

    return(metadata_create(survey_paths = survey))
  }

  if (is.list(survey) && !is.data.frame(survey)) {
    return(metadata_create(survey_list = survey))
  }

  if (!is.survey(survey)) {
    stop(
      "'survey' must be a survey or survey_df object.",
      call. = FALSE
    )
  }

  filename <- attr(survey, "filename", exact = TRUE)
  id <- survey_id(survey)

  if (is.null(filename)) {
    filename <- "unknown"
  }

  if (is.null(id)) {
    id <- "missing"
  }

  if (ncol(survey) == 0L) {
    return(metadata_initialize(
      filename = filename,
      id = paste0(filename, " could not be read.")
    ))
  }

  var_label_orig <- vapply(
    survey,
    function(x) {
      label <- labelled::var_label(x)

      if (is.null(label)) {
        return("")
      }

      as.character(label)
    },
    character(1)
  )

  class_orig <- vapply(
    survey,
    function(x) class(x)[1],
    character(1)
  )

  value_metadata <- lapply(
    survey,
    metadata_value_labels
  )

  tibble::tibble(
    filename = filename,
    id = id,
    var_name_orig = names(survey),
    class_orig = unname(class_orig),
    var_label_orig = var_label_normalize(
      unname(var_label_orig)
    ),
    labels = lapply(value_metadata, `[[`, "labels"),
    valid_labels = lapply(value_metadata, `[[`, "valid_labels"),
    na_labels = lapply(value_metadata, `[[`, "na_labels"),
    na_range = lapply(value_metadata, `[[`, "na_range"),
    n_labels = vapply(
      value_metadata,
      `[[`,
      numeric(1),
      "n_labels"
    ),
    n_valid_labels = vapply(
      value_metadata,
      `[[`,
      numeric(1),
      "n_valid_labels"
    ),
    n_na_labels = vapply(
      value_metadata,
      `[[`,
      numeric(1),
      "n_na_labels"
    )
  ) %>%
    as.data.frame()
}


#' Extract value label metadata from a variable
#'
#' Classify value labels according to discrete missing value
#' codes and inclusive missing value ranges.
#' Preserve the original value codes and their labels.
#'
#' @param x A survey variable.
#'
#' @return A list containing value labels, valid labels,
#'   missing labels, the missing value range and category
#'   counts.
#' @keywords internal
#' @noRd
metadata_value_labels <- function(x) {
  labels <- labelled::val_labels(x)
  na_values <- labelled::na_values(x)
  na_range <- labelled::na_range(x)

  if (is.null(na_range)) {
    na_range <- NA_character_
  }

  if (is.null(labels) || length(labels) == 0L) {
    return(list(
      labels = NA_character_,
      valid_labels = NA_character_,
      na_labels = NA_character_,
      na_range = na_range,
      n_labels = 0,
      n_valid_labels = 0,
      n_na_labels = 0
    ))
  }

  is_missing <- labels %in% na_values

  if (is.numeric(labels) &&
    is.numeric(na_range) &&
    length(na_range) == 2L &&
    !anyNA(na_range)) {
    is_missing <- is_missing |
      (
        !is.na(labels) &
          labels >= min(na_range) &
          labels <= max(na_range)
      )
  }

  valid_labels <- labels[!is_missing]
  na_labels <- labels[is_missing]

  list(
    labels = labels,
    valid_labels = valid_labels,
    na_labels = na_labels,
    na_range = na_range,
    n_labels = length(labels),
    n_valid_labels = length(valid_labels),
    n_na_labels = length(na_labels)
  )
}


#' Initialize an empty survey metadata table
#'
#' Create a single placeholder metadata record for a survey
#' without variables.
#'
#' @param filename Original survey file name.
#' @param id Survey identifier.
#'
#' @return A data frame with the standard twelve-column
#'   metadata schema and zero labelled categories.
#' @keywords internal
#' @noRd
metadata_initialize <- function(filename, id) {
  tibble::tibble(
    filename = filename,
    id = id,
    var_name_orig = NA_character_,
    class_orig = NA_character_,
    var_label_orig = NA_character_,
    labels = list(NA_character_),
    valid_labels = list(NA_character_),
    na_labels = list(NA_character_),
    na_range = list(NA_character_),
    n_labels = 0,
    n_valid_labels = 0,
    n_na_labels = 0
  ) %>%
    as.data.frame()
}
