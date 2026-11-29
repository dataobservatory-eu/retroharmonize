#' Read a Stata survey file
#'
#' Import a Stata (`.dta`) survey file with harmonized
#' variable labels, value labels and survey metadata.
#'
#' @details
#' This function wraps [haven::read_dta()] and adds
#' survey-specific observation identifiers, harmonized
#' labelled vectors and provenance metadata.
#'
#' Variables with value labels are converted to
#' `labelled_spss_survey` vectors. Labelled numeric or
#' character variables without value label definitions
#' are converted to ordinary vectors.
#'
#' Variable labels and the original column order are
#' preserved. A `rowid` column is added as the first
#' variable, with observation identifiers prefixed by
#' the survey identifier.
#'
#' If an existing file cannot be imported by haven,
#' an empty survey is returned with a warning.
#' Nonexistent files raise an error.
#'
#' @param file Path to a Stata survey file.
#' @param id Optional survey identifier. Defaults to
#'   the filename without its extension.
#' @param doi Optional DOI identifier for the survey.
#' @param .name_repair Column name repair strategy passed
#'   to [haven::read_dta()].
#'
#' @return A [survey()] object inheriting from
#'   `data.frame` and `tbl_df`, with survey metadata
#'   and provenance attributes.
#'
#'   Additional attributes include:
#'
#'   - `object_size`: size of the imported data in bytes.
#'   - `source_file_size`: size of the source file in bytes.
#'
#' @family import functions
#' @seealso [read_surveys()], [read_spss()], [read_rds()]
#'
#' @examples
#' \donttest{
#' path <- system.file(
#'   "examples",
#'   "iris.dta",
#'   package = "haven"
#' )
#'
#' survey_object <- read_dta(path)
#'
#' attr(survey_object, "id")
#' attr(survey_object, "filename")
#' }
#'
#' @export
read_dta <- function(file,
                     id = NULL,
                     doi = NULL,
                     .name_repair = "unique") {
  source_file_info <- valid_file_info(file)
  filename <- fs::path_file(file)

  result <- purrr::safely(haven::read_dta)(
    file = file,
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

  labelled::var_label(tmp$rowid) <-
    paste0("Unique identifier in ", id)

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
      if (length(labelled::val_labels(x)) > 0L) {
        x <- as_labelled_spss_survey(x, id = id)
      } else if (is.double(x)) {
        x <- as.numeric(x)
      } else if (is.character(x)) {
        x <- as.character(x)
      }
    }

    labelled::var_label(x) <- original_labels[[i]]

    tmp[[i]] <- x
  }

  return_survey <- survey(
    tmp,
    id = id,
    filename = filename,
    doi = doi
  )

  attr(return_survey, "object_size") <-
    as.numeric(utils::object.size(tibble::as_tibble(tmp)))

  attr(return_survey, "source_file_size") <-
    source_file_info$size

  return_survey
}
