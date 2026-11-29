#' Document survey lists
#'
#' Summarize the identifiers, dimensions, memory requirements
#' and file attributes of survey datasets.
#'
#' @details
#' Surveys can be documented either from objects already
#' loaded into memory or directly from source files.
#'
#' When `survey_list` is supplied, the function documents
#' the survey identifiers, filenames, dimensions and memory
#' requirements without reading the source files again.
#'
#' When `survey_paths` is supplied, the function reads each
#' file sequentially and additionally documents its file size,
#' last access time and last modification time.
#'
#' If both arguments are supplied, `survey_list` takes
#' precedence.
#'
#' @param survey_list A list of objects of class [survey()]
#'   or [survey_df()].
#' @param survey_paths A character vector of paths to survey
#'   files. Defaults to `NULL`.
#' @param .f An optional function used to import survey files.
#'   If `NULL`, the import function is determined by
#'   [read_survey()]. See [read_rds()], [read_spss()] and
#'   [read_dta()] for supported import functions.
#'
#' @return A tibble with one row per survey and the following
#'   columns:
#'
#' \describe{
#'   \item{id}{Survey identifier. For file-based documentation,
#'     the filename without its extension.}
#'   \item{filename}{Original survey filename.}
#'   \item{ncol}{Number of variables.}
#'   \item{nrow}{Number of observations.}
#'   \item{object_size}{Size of the survey object in memory,
#'     in bytes.}
#' }
#'
#' When documenting source files, three additional columns
#' are returned:
#'
#' \describe{
#'   \item{file_size}{Size of the source file in bytes.}
#'   \item{accessed}{Last file access time as a character
#'     string.}
#'   \item{last_modified}{Last file modification time as a
#'     character string.}
#' }
#'
#' When documenting an in-memory survey list, the result also
#' has an `original_list` attribute containing the expression
#' supplied as `survey_list`.
#'
#' @family documentation functions
#' @seealso [metadata_create()], [read_surveys()],
#'   [utils::object.size()]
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
#' documented <- document_surveys(
#'   survey_list = example_surveys
#' )
#'
#' attr(documented, "original_list")
#' documented
#'
#' document_surveys(survey_paths = survey_files)
#'
#' @importFrom tibble tibble
#' @importFrom utils object.size
#' @export
document_surveys <- function(survey_list = NULL,
                             survey_paths = NULL,
                             .f = NULL) {
  if (!is.null(survey_list)) {
    validate_survey_list(survey_list)
  } else if (!is.null(survey_paths)) {
    validate_survey_files(survey_paths)
  } else {
    stop(
      paste0(
        "Either 'survey_list' or 'survey_paths' ",
        "must be supplied."
      ),
      call. = FALSE
    )
  }

  if (!is.null(survey_list)) {
    return_df <- tibble(
      id = vapply(
        survey_list,
        function(x) attr(x, "id"),
        character(1)
      ),
      filename = vapply(
        survey_list,
        function(x) attr(x, "filename"),
        character(1)
      ),
      ncol = vapply(survey_list, ncol, integer(1)),
      nrow = vapply(survey_list, nrow, integer(1)),
      object_size = vapply(
        survey_list,
        utils::object.size,
        double(1)
      )
    )

    attr(return_df, "original_list") <-
      deparse(substitute(survey_list))

    return_df
  } else {
    survey_files <- fs::path_file(survey_paths)

    tmp <- tibble(
      id = fs::path_ext_remove(survey_files),
      filename = survey_files,
      ncol = NA_real_,
      nrow = NA_real_,
      object_size = NA_real_,
      file_size = NA_real_,
      accessed = NA_character_,
      last_modified = NA_character_
    )

    for (i in seq_along(survey_files)) {
      file_info <- file.info(survey_paths[i])

      tmp$file_size[i] <- file_info$size
      tmp$accessed[i] <- as.character(file_info$atime)
      tmp$last_modified[i] <- as.character(file_info$mtime)
    }

    for (i in seq_along(survey_files)) {
      message(
        length(survey_files), "/", i, " ",
        survey_files[i]
      )

      tmp_survey <- read_survey(
        survey_paths[i],
        .f
      )

      if (!is.null(tmp_survey)) {
        tmp$object_size[i] <- object.size(tmp_survey)
        tmp$ncol[i] <- ncol(tmp_survey)
        tmp$nrow[i] <- nrow(tmp_survey)
      } else {
        next
      }
    }

    return_df <- tmp
  }

  return_df
}

#' @rdname document_surveys
#' @param waves A list of objects of class [survey()]
#'   or [survey_df()].
#' @details
#' `document_waves()` is deprecated.
#' Use `document_surveys()` instead.
#' @export
document_waves <- function(waves) {
  .Deprecated("document_surveys")

  document_surveys(survey_list = waves)
}
