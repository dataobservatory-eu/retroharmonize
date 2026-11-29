#' Read an SPSS survey file
#'
#' Import an SPSS survey file in `.sav`, `.zsav` or `.por`
#' format with harmonized variable labels, value labels,
#' missing value definitions and survey metadata.
#'
#' @details
#' This function wraps [haven::read_spss()] and adds
#' survey-specific observation identifiers, harmonized
#' labelled vectors and provenance metadata.
#'
#' Variables with value labels or user-defined missing
#' value definitions are converted to
#' `labelled_spss_survey` vectors.
#'
#' User-defined missing codes and missing ranges are
#' preserved when `user_na = TRUE`, even when the
#' source variable has no value labels.
#'
#' When `user_na = FALSE`, user-defined missing values
#' are converted to ordinary `NA` values by haven.
#'
#' Labelled numeric or character variables without
#' value labels or missing value definitions are
#' converted to ordinary vectors.
#'
#' Variable labels and original column order are
#' preserved. A `rowid` column is added as the first
#' variable, with observation identifiers prefixed by
#' the survey identifier.
#'
#' If an existing file cannot be imported by haven,
#' an empty survey is returned with a warning.
#' Nonexistent files raise an error.
#'
#' @param file Path to an SPSS survey file.
#' @param user_na Logical. Preserve user-defined missing
#'   values and their definitions? Defaults to `TRUE`.
#' @param dataset_bibentry Optional bibliographic metadata
#'   created with [dataset::dublincore()] or
#'   [dataset::datacite()].
#' @param id Optional survey identifier. Defaults to
#'   the filename without its extension.
#' @param doi Optional DOI identifier for the survey.
#' @param .name_repair Column name repair strategy passed
#'   to [haven::read_spss()].
#'
#' @return A [survey_df()] object with survey metadata,
#'   labelled variables and provenance attributes.
#'
#'   Additional attributes include:
#'
#'   - `id`: survey identifier.
#'   - `doi`: DOI identifier, when available.
#'   - `filename`: original source filename.
#'   - `object_size`: size of the imported data in bytes.
#'   - `source_file_size`: size of the source file in bytes.
#'
#'   An unreadable file returns an empty [survey()] object.
#'
#' @family import functions
#' @seealso [read_surveys()], [read_dta()], [read_rds()],
#'   [labelled_spss_survey()]
#'
#' @examples
#' path <- system.file(
#'   "examples",
#'   "iris1.sav",
#'   package = "retroharmonize"
#' )
#'
#' survey_object <- read_spss(path)
#'
#' attr(survey_object, "id")
#' attr(survey_object, "filename")
#'
#' @export
read_spss <- function(file,
                      user_na = TRUE,
                      dataset_bibentry = NULL,
                      id = NULL,
                      doi = NULL,
                      .name_repair = "unique") {
  source_file_info <- valid_file_info(file)
  filename <- fs::path_file(file)

  result <- purrr::safely(haven::read_spss)(
    file = file,
    user_na = user_na,
    .name_repair = .name_repair
  )

  if (!is.null(result$error)) {
    warning(
      conditionMessage(result$error),
      "\nReturning an empty survey.",
      call. = FALSE
    )

    return(
      survey(
        data.frame(),
        id = "Could not read file",
        filename = filename,
        doi = doi
      )
    )
  }

  tmp <- result$result

  if (is.null(id)) {
    id <- fs::path_ext_remove(filename)
  }

  if (is.null(doi) && "doi" %in% names(tmp)) {
    doi <- tmp$doi[1]
  }

  tmp <- tibble::rowid_to_column(tmp, var = "rowid")

  tmp$rowid <- paste0(id, "_", tmp$rowid)

  labelled::var_label(tmp$rowid) <- "Unique ID"

  original_labels <- lapply(
    tmp,
    function(x) {
      label <- labelled::var_label(x)
      if (is.null(label)) "" else label
    }
  )

  for (i in seq_along(tmp)) {
    x <- tmp[[i]]

    if (inherits(x, "haven_labelled")) {
      has_value_labels <- length(labelled::val_labels(x)) > 0L
      has_na_values <- length(labelled::na_values(x)) > 0L
      has_na_range <- length(labelled::na_range(x)) > 0L

      if (has_value_labels || has_na_values || has_na_range) {
        x <- labelled_spss_survey(
          x = vctrs::vec_data(x),
          labels = labelled::val_labels(x),
          label = original_labels[[i]],
          na_values = labelled::na_values(x),
          na_range = labelled::na_range(x),
          id = id,
          name_orig = names(tmp)[i]
        )
      } else if (is.double(x)) {
        x <- as.numeric(x)
      } else if (is.character(x)) {
        x <- as.character(x)
      }
    }

    labelled::var_label(x) <- original_labels[[i]]

    tmp[[i]] <- x
  }

  persistent_id <- if (!is.null(doi)) doi else id

  return_survey <- survey_df(
    tmp,
    dataset_bibentry = dataset_bibentry,
    filename = filename,
    identifier = persistent_id
  )

  attr(return_survey, "object_size") <-
    as.numeric(utils::object.size(tibble::as_tibble(tmp)))

  attr(return_survey, "source_file_size") <-
    source_file_info$size

  if (dataset::dataset_title(return_survey) == "Untitled Dataset") {
    dataset::dataset_title(
      return_survey,
      overwrite = TRUE
    ) <- "Untitled Survey"
  }

  # Retain backward-compatible survey metadata.
  attr(return_survey, "id") <- id
  attr(return_survey, "doi") <- doi

  return_survey
}
