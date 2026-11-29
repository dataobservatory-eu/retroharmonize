#' Read survey files into memory or save as RDS files
#'
#' Import one or more survey files using a consistent
#' survey import interface.
#'
#' @details
#' When `.f` is `NULL`, the import function is selected
#' automatically from the file extension, regardless of case.
#'
#' The supported formats and corresponding import functions are:
#'
#' \describe{
#'   \item{`.sav`, `.por`}{[read_spss()]}
#'   \item{`.dta`}{[read_dta()]}
#'   \item{`.rds`}{[read_rds()]}
#'   \item{`.csv`}{[read_csv()]}
#' }
#'
#' Alternatively, supply a supported import function name
#' or a function object through `.f`.
#'
#' Custom import functions must accept a file path as their
#' first argument and return a survey object. Additional
#' arguments are forwarded to the import function.
#'
#' Missing files are excluded with a warning. If none of
#' the supplied files exist, an error is raised.
#'
#' Errors raised during import are reported and a `NULL`
#' element is returned for the affected file.
#'
#' When `export_path` is supplied, imported surveys are
#' saved using [base::saveRDS()]. If the export directory
#' does not exist, the survey is returned in memory with
#' a warning.
#'
#' @param survey_paths A character vector of paths to
#'   survey files.
#' @param .f An import function, a supported import function
#'   name, or `NULL` for automatic format detection.
#' @param export_path Optional directory where imported
#'   surveys are saved as RDS files.
#' @param ids Optional character vector of survey identifiers,
#'   with one element per supplied file.
#' @param dois Optional character vector of DOI identifiers,
#'   with one element per supplied file.
#' @param ... Additional arguments passed to the import
#'   function.
#'
#' @return
#' A list containing one element per existing input file.
#'
#' When `export_path` is `NULL`, the elements are
#' [survey()] or [survey_df()] objects.
#'
#' When export succeeds, the corresponding list elements
#' contain the exported RDS filenames.
#'
#' Import errors may result in `NULL` elements.
#'
#' @family import functions
#' @seealso [survey()], [survey_df()], [read_rds()],
#'   [read_spss()], [read_dta()], [read_csv()]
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
#' surveys <- read_surveys(survey_files)
#'
#' surveys <- read_surveys(
#'   survey_files,
#'   .f = "read_rds"
#' )
#'
#' surveys <- read_surveys(
#'   survey_files,
#'   .f = read_rds
#' )
#'
#' @export
read_surveys <- function(survey_paths,
                         .f = NULL,
                         export_path = NULL,
                         ids = NULL,
                         dois = NULL,
                         ...) {
  if (!is.null(ids) &&
    length(ids) != length(survey_paths)) {
    stop(
      "Length of 'ids' must match 'survey_paths'.",
      call. = FALSE
    )
  }

  if (!is.null(dois) &&
    length(dois) != length(survey_paths)) {
    stop(
      "Length of 'dois' must match 'survey_paths'.",
      call. = FALSE
    )
  }

  existing_files <- which(file.exists(survey_paths))
  missing_files <- which(!file.exists(survey_paths))

  if (length(existing_files) == 0L) {
    stop(
      "None of the files on 'survey_paths' exist.",
      call. = FALSE
    )
  }

  if (length(missing_files) > 0L) {
    warning(
      "Some files on 'survey_paths' do not exist:\n",
      paste(survey_paths[missing_files], collapse = ";\n"),
      call. = FALSE
    )
  }

  lapply(
    existing_files,
    function(i) {
      read_survey(
        file_path = survey_paths[i],
        .f = .f,
        export_path = export_path,
        id = if (is.null(ids)) NULL else ids[[i]],
        doi = if (is.null(dois)) NULL else dois[[i]],
        ...
      )
    }
  )
}


#' Read an individual survey file
#'
#' Import a single survey file and optionally export it
#' as an RDS file.
#'
#' @inheritParams read_surveys
#' @param file_path Path to the survey file.
#' @param id Optional survey identifier.
#' @param doi Optional DOI identifier.
#'
#' @return A survey object, an exported RDS filename,
#'   or `NULL` if the import fails.
#'
#' @keywords internal
#' @noRd
read_survey <- function(file_path,
                        .f = NULL,
                        export_path = NULL,
                        doi = NULL,
                        id = NULL,
                        ...) {
  if (!isTRUE(fs::file_exists(file_path))) {
    stop(
      paste0("The file ", file_path, " does not exist."),
      call. = FALSE
    )
  }

  if (is.null(.f)) {
    .f <- find_import_function(file_path)
  }

  if (is.function(.f)) {
    importer <- .f
  } else {
    if (!is.character(.f) ||
      length(.f) != 1L ||
      is.na(.f)) {
      stop(
        paste0(
          "Import function must be a function ",
          "or a supported function name."
        ),
        call. = FALSE
      )
    }

    importer <- switch(.f,
      read_rds = read_rds,
      read_spss = read_spss,
      read_dta = read_dta,
      read_csv = read_csv,
      NULL
    )

    if (is.null(importer)) {
      stop(
        paste0("Unknown import function: ", .f, "."),
        call. = FALSE
      )
    }
  }

  arguments <- list(file_path)

  if (!is.null(id)) {
    arguments$id <- id
  }

  if (!is.null(doi)) {
    arguments$doi <- doi
  }

  arguments <- c(arguments, list(...))

  res <- purrr::safely(
    function() do.call(importer, arguments)
  )()

  if (!is.null(res$error)) {
    message(conditionMessage(res$error))
    message("Error importing survey: ", file_path)
    message("Returning NULL for this file.")

    return(NULL)
  }

  imported_survey <- res$result

  if (is.null(imported_survey)) {
    return(NULL)
  }

  if (is.null(export_path)) {
    return(imported_survey)
  }

  if (!isTRUE(fs::dir_exists(export_path))) {
    warning(
      "Cannot save to ", export_path,
      ", returning to memory instead.",
      call. = FALSE
    )

    return(imported_survey)
  }

  source_file_name <- attr(
    imported_survey,
    "filename",
    exact = TRUE
  )

  if (is.null(source_file_name)) {
    source_file_name <- fs::path_file(file_path)
  }

  new_file_name <- paste0(
    fs::path_ext_remove(
      fs::path_file(source_file_name)
    ),
    ".rds"
  )

  saveRDS(
    imported_survey,
    file = file.path(export_path, new_file_name),
    version = 2
  )

  new_file_name
}


#' Find an import function by file extension
#'
#' Select a supported survey import function based on
#' the case-insensitive file extension.
#'
#' @param file_path Path to a survey file.
#'
#' @return A character string containing the name of
#'   the appropriate import function.
#'
#' @keywords internal
#' @noRd
find_import_function <- function(file_path) {
  survey_file_ext <- tolower(fs::path_ext(file_path))

  switch(survey_file_ext,
    sav = "read_spss",
    por = "read_spss",
    rds = "read_rds",
    dta = "read_dta",
    csv = "read_csv",
    stop(
      paste0(
        "No adequate importing function was found for ",
        file_path, "."
      ),
      call. = FALSE
    )
  )
}
