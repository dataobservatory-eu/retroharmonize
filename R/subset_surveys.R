#' Subset surveys
#'
#' Retain selected variables from one or more surveys, either
#' loaded in memory or read sequentially from files.
#'
#' @details
#' When a crosswalk table is supplied, surveys are matched by
#' their identifiers and variables are selected using
#' `var_name_orig`. Original variable names, values and labels
#' are preserved.
#'
#' In-memory surveys retain their original ordering.
#' Crosswalk rows do not determine survey ordering.
#'
#' Variables unavailable in a survey are silently omitted.
#'
#' @param survey_list A survey object or a list of survey objects.
#'   If `NULL`, surveys are read from files.
#' @param survey_paths A character vector of survey file paths.
#' @param rowid Name of the observation identifier column.
#'   Defaults to `"rowid"`.
#' @param subset_name Character string appended to subset filenames.
#' @param subset_vars Character vector of variables to retain.
#'   If `NULL`, all variables are retained unless a crosswalk
#'   table is supplied.
#' @param crosswalk_table An optional crosswalk table created
#'   with [crosswalk_table_create()].
#' @param import_path Optional directory containing survey files.
#' @param export_path Optional directory for exporting subsetted
#'   surveys as RDS files.
#'
#' @return A list of subsetted survey objects, or a character
#'   vector of exported filenames when `export_path` is supplied.
#'
#' @family subsetting functions
#' @seealso [crosswalk_table_create()], [crosswalk()],
#'   [read_surveys()]
#'
#' @examples
#' s <- read_rds(
#'   system.file("examples", "ZA7576.rds",
#'     package = "retroharmonize"
#'   )
#' )
#'
#' subset_surveys(
#'   survey_list = s,
#'   subset_vars = c("rowid", "isocntry", "qa14_1"),
#'   subset_name = "example"
#' )
#'
#' @export
subset_surveys <- function(survey_list = NULL,
                           survey_paths = NULL,
                           rowid = "rowid",
                           subset_name = "subset",
                           subset_vars = NULL,
                           crosswalk_table = NULL,
                           import_path = NULL,
                           export_path = NULL) {
  # Validate inputs.
  if (!is.null(crosswalk_table)) {
    is.crosswalk_table(crosswalk_table)
  }

  if (!is.null(survey_paths)) {
    validate_survey_files(survey_paths)
  }

  if (!is.null(import_path) &&
    !isTRUE(fs::dir_exists(import_path))) {
    stop(
      "'import_path' is not a valid directory.",
      call. = FALSE
    )
  }

  if (!is.null(export_path) &&
    !isTRUE(fs::dir_exists(export_path))) {
    stop(
      "'export_path' is not a valid directory.",
      call. = FALSE
    )
  }

  # Select variables for an individual survey.
  variables_for_survey <- function(id) {
    if (is.null(crosswalk_table)) {
      return(subset_vars)
    }

    unique(as.character(
      crosswalk_table$var_name_orig[
        crosswalk_table$id == id
      ]
    ))
  }

  # Subset surveys already loaded in memory.
  if (!is.null(survey_list)) {
    validate_survey_list(survey_list)

    if (is.survey(survey_list)) {
      survey_list <- list(survey_list)
    }

    if (!is.null(crosswalk_table)) {
      available_ids <- vapply(
        survey_list,
        survey_id,
        character(1)
      )

      survey_list <- survey_list[
        available_ids %in% crosswalk_table$id
      ]
    }

    result <- lapply(
      survey_list,
      function(x) {
        subset_survey_memory(
          this_survey = x,
          subset_vars = variables_for_survey(survey_id(x)),
          subset_name = subset_name,
          export_path = export_path,
          rowid = rowid
        )
      }
    )
  } else {
    # Resolve survey file paths.
    if (!is.null(survey_paths)) {
      files_to_subset <- survey_paths
    } else if (!is.null(import_path)) {
      files_to_subset <- list.files(
        import_path,
        pattern = "\\.(rds|sav|por|dta|csv)$",
        full.names = TRUE,
        ignore.case = TRUE
      )
    } else if (!is.null(crosswalk_table)) {
      files_to_subset <- unique(crosswalk_table$filename)
    } else {
      stop(
        "No surveys or survey file paths were supplied.",
        call. = FALSE
      )
    }

    if (!is.null(crosswalk_table)) {
      files_to_subset <- files_to_subset[
        basename(files_to_subset) %in%
          basename(crosswalk_table$filename)
      ]
    }

    validate_survey_files(files_to_subset)

    # Read and subset one survey at a time.
    result <- lapply(
      files_to_subset,
      function(path) {
        id <- fs::path_ext_remove(basename(path))

        if (!is.null(crosswalk_table)) {
          id <- unique(as.character(
            crosswalk_table$id[
              basename(crosswalk_table$filename) ==
                basename(path)
            ]
          ))

          if (length(id) != 1L) {
            stop(
              paste0(
                "Expected one survey ID for file: ",
                path
              ),
              call. = FALSE
            )
          }
        }

        subset_survey_file(
          file_path = path,
          subset_vars = variables_for_survey(id),
          subset_name = subset_name,
          id = id,
          export_path = export_path,
          rowid = rowid
        )
      }
    )
  }

  if (!is.null(export_path)) {
    return(as.character(unlist(result, use.names = FALSE)))
  }

  result
}
