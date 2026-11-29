#' Crosswalk and harmonize surveys
#'
#' Harmonize one or more surveys using a crosswalk table that defines how
#' variable names, value labels, numeric codes, and variable classes should
#' be aligned across surveys.
#'
#' A crosswalk table can be created with [crosswalk_table_create()] or supplied
#' manually as a data frame. At a minimum, the table must contain columns
#' `id`, `var_name_orig`, and `var_name_target`. Additional columns enable
#' harmonization of value labels, numeric codes, missing values, and variable
#' classes.
#'
#' @param crosswalk_table A crosswalk table created with
#'   [crosswalk_table_create()] or a data frame containing at least the columns
#'   `id`, `var_name_orig`, and `var_name_target`.
#'
#'   If the columns `val_label_orig` and `val_label_target` are present,
#'   value labels are harmonized. If `val_numeric_orig` and
#'   `val_numeric_target` are present, numeric codes are harmonized.
#'   If `class_target` is present, variables are coerced to the specified
#'   target class (`"factor"`, `"numeric"`, or `"character"`) using
#'   [as_factor()], [as_numeric()], or [as_character()].
#'
#' @param survey_list A list of survey objects to be harmonized.
#'
#' @param survey_paths Optional character vector of file paths to surveys.
#'   Used when surveys must be read from disk before harmonization.
#'
#' @param import_path Optional base directory used to resolve `survey_paths`.
#'   This is primarily intended for workflows where surveys are stored outside
#'   the current working directory.
#'
#' @param na_values Optional named vector defining numeric codes to be treated
#'   as missing values. Names correspond to missing-value labels.
#'
#' @return
#' `crosswalk_surveys()` returns a list of harmonized survey
#' data frames.
#'
#' `crosswalk()` returns a single data frame combining the
#' harmonized surveys by row.
#'
#' @seealso
#' [crosswalk_table_create()] to create a crosswalk table,
#' [harmonize_survey_variables()] for lower-level variable harmonization.
#'
#' @family harmonization functions
#'
#' @examples
#' \dontrun{
#' examples_dir <- system.file("examples", package = "retroharmonize")
#' survey_files <- dir(examples_dir, pattern = "\\.rds$")
#'
#' surveys <- read_surveys(
#'   file.path(examples_dir, survey_files)
#' )
#'
#' metadata <- metadata_create(survey_list = surveys)
#'
#' crosswalk_table <- crosswalk_table_create(metadata)
#'
#' harmonized <- crosswalk_surveys(
#'   crosswalk_table = crosswalk_table,
#'   survey_list = surveys
#' )
#' }
#' @export
crosswalk_surveys <- function(crosswalk_table,
                              survey_list = NULL,
                              survey_paths = NULL,
                              import_path = NULL,
                              na_values = NULL) {
  # ------------------------------------------------------------------
  # 0. Validate inputs
  # ------------------------------------------------------------------
  is.crosswalk_table(crosswalk_table)

  if (is.null(survey_list)) {
    stop("`survey_list` must be provided.", call. = FALSE)
  }

  # ------------------------------------------------------------------
  # 1. Keep only surveys referenced in the crosswalk table
  # ------------------------------------------------------------------
  survey_ids <- vapply(
    survey_list,
    function(x) attr(x, "id"),
    character(1)
  )

  keep <- survey_ids %in% unique(crosswalk_table$id)

  if (!any(keep)) {
    stop(
      "No surveys match IDs found in the crosswalk table.",
      call. = FALSE
    )
  }

  if (any(!keep)) {
    warning(
      paste0(
        "Surveys excluded because they are not referenced ",
        "in the crosswalk table: ",
        paste(unique(survey_ids[!keep]), collapse = ", ")
      ),
      call. = FALSE
    )
  }

  survey_list <- survey_list[keep]


  # ------------------------------------------------------------------
  # 2. Harmonize variable names (structural harmonization)
  # ------------------------------------------------------------------
  harmonized_surveys <- harmonize_survey_variables(
    survey_list = survey_list,
    survey_paths = survey_paths,
    import_path = import_path,
    crosswalk_table = crosswalk_table
  )

  # ------------------------------------------------------------------
  # 3. Helper: relabel values within a single survey
  # ------------------------------------------------------------------
  relabel_survey <- function(survey, selection) {
    selection <- selection %>%
      dplyr::filter(!is.na(val_label_orig))

    vars <- unique(selection$var_name_target)
    if (length(vars) == 0) {
      return(survey)
    }

    for (var in vars) {
      mapping <- selection %>%
        dplyr::filter(var_name_target == var)

      if (!is.numeric(mapping$val_numeric_target)) {
        stop("`val_numeric_target` must be numeric.", call. = FALSE)
      }

      # Determine NA values (crosswalk overrides user input)
      local_na_values <- NULL
      if (all(c("na_numeric_target", "na_label_target") %in% names(mapping))) {
        idx <- !is.na(mapping$na_numeric_target)
        if (any(idx)) {
          local_na_values <- mapping$na_numeric_target[idx]
          names(local_na_values) <- mapping$na_label_target[idx]
        }
      } else {
        local_na_values <- na_values
      }

      # Validate source coding before applying exact label mappings.
      harmonize_one <- function(x) {
        source_labels <- labelled::val_labels(x)
        source_names <- names(source_labels)

        # Reject ambiguous source labels used in the crosswalk.
        ambiguous_labels <- intersect(
          source_names[duplicated(source_names)],
          mapping$val_label_orig
        )

        if (length(ambiguous_labels) > 0L) {
          stop(
            paste0(
              "Ambiguous source value labels for variable '",
              var, "': ",
              paste(ambiguous_labels, collapse = ", ")
            ),
            call. = FALSE
          )
        }

        # Validate original code-label associations.
        if ("val_numeric_orig" %in% names(mapping)) {
          actual_codes <- unname(
            source_labels[mapping$val_label_orig]
          )

          contradictory <- which(
            !is.na(mapping$val_numeric_orig) &
              (
                is.na(actual_codes) |
                  actual_codes != mapping$val_numeric_orig
              )
          )

          if (length(contradictory) > 0L) {
            stop(
              paste0(
                "Original value codes do not match source labels ",
                "for variable '", var, "': ",
                paste(
                  mapping$val_label_orig[contradictory],
                  collapse = ", "
                )
              ),
              call. = FALSE
            )
          }
        }

        harmonize_values_internal(
          x = x,
          harmonize_labels = list(
            from = mapping$val_label_orig,
            to = mapping$val_label_target,
            numeric_values = mapping$val_numeric_target
          ),
          na_values = local_na_values,
          fixed = TRUE
        )
      }

      survey <- survey %>%
        dplyr::mutate(dplyr::across(dplyr::any_of(var), harmonize_one))
    }

    survey
  }

  # ------------------------------------------------------------------
  # 4. Harmonize a single survey (labels + classes)
  # ------------------------------------------------------------------
  harmonize_one_survey <- function(survey) {
    survey_id <- attr(survey, "id")
    if (length(survey_id) == 0) {
      stop("Survey has no `id` attribute.", call. = FALSE)
    }

    survey <- survey %>%
      dplyr::mutate(id = survey_id) %>%
      dplyr::relocate(id, .before = dplyr::everything())

    selection <- crosswalk_table %>%
      dplyr::filter(id == survey_id)

    if (all(c(
      "val_label_orig", "val_label_target",
      "val_numeric_target"
    ) %in%
      names(selection))) {
      survey <- relabel_survey(survey, selection)
    }

    if (!"class_target" %in% names(selection)) {
      return(survey)
    }

    survey %>%
      dplyr::mutate(
        dplyr::across(
          selection$var_name_target[selection$class_target == "factor"],
          as_factor
        ),
        dplyr::across(
          selection$var_name_target[selection$class_target == "character"],
          as_character
        ),
        dplyr::across(
          selection$var_name_target[selection$class_target == "numeric"],
          as_numeric
        )
      )
  }

  # ------------------------------------------------------------------
  # 5. Apply safely to all surveys
  # ------------------------------------------------------------------
  results <- purrr::map(
    harmonized_surveys,
    purrr::safely(harmonize_one_survey)
  )

  # Extract complete error messages, including nested causes.
  errors <- purrr::map_chr(
    results,
    ~ if (is.null(.x$error)) {
      ""
    } else {
      conditionMessage(.x$error)
    }
  )

  if (any(errors != "")) {
    error_table <- tibble::tibble(
      id = vapply(
        harmonized_surveys,
        function(x) attr(x, "id"), character(1)
      ),
      error = errors
    )

    stop(
      paste0(
        "The following surveys could not be harmonized:\n",
        paste(
          paste0(error_table$id, ": ", error_table$error),
          collapse = "\n\n"
        )
      ),
      call. = FALSE
    )
  }

  # ------------------------------------------------------------------
  # 6. Return harmonized surveys
  # ------------------------------------------------------------------
  purrr::map(results, "result")
}

#' @title Validate a crosswalk table
#' @rdname crosswalk_table_create
#' @param ctable A data frame to validate as a crosswalk table.
#' @family metadata functions
#' @export
is.crosswalk_table <- function(ctable) {
  if (!is.data.frame(ctable)) {
    stop(
      paste0(
        "The cross table should be a data frame object ",
        "(data.frame, tibble, or similar.)"
      ),
      call. = FALSE
    )
  }

  required_columns <- c(
    "id", "var_name_orig", "var_name_target"
  )

  if (!all(required_columns %in% names(ctable))) {
    stop(
      paste0(
        "The crosstable must have at least an 'id' and a ",
        "'var_name_orig', 'var_name_target' columns."
      ),
      call. = FALSE
    )
  }

  # Validate consistency of original-to-target value mappings.
  mapping_columns <- c(
    "val_numeric_orig",
    "val_numeric_target",
    "val_label_target"
  )

  if (all(mapping_columns %in% names(ctable))) {
    contradictions <- ctable %>%
      dplyr::filter(!is.na(.data$val_numeric_orig)) %>%
      dplyr::distinct(
        .data$id,
        .data$var_name_orig,
        .data$var_name_target,
        .data$val_numeric_orig,
        .data$val_numeric_target,
        .data$val_label_target
      ) %>%
      dplyr::group_by(
        .data$id,
        .data$var_name_orig,
        .data$var_name_target,
        .data$val_numeric_orig
      ) %>%
      dplyr::tally() %>%
      dplyr::filter(.data$n > 1L) %>%
      dplyr::ungroup()

    if (nrow(contradictions) > 0L) {
      stop(
        paste0(
          "Contradictory value mappings:\n",
          paste(
            paste0(
              "Survey '", contradictions$id,
              "', variable '", contradictions$var_name_orig,
              "', original code ", contradictions$val_numeric_orig
            ),
            collapse = "\n"
          )
        ),
        call. = FALSE
      )
    }
  }

  # Validate uniqueness of target variable names within each survey.
  duplicates <- ctable %>%
    dplyr::distinct(id, var_name_orig, var_name_target) %>%
    dplyr::group_by(var_name_target, id) %>%
    dplyr::tally() %>%
    dplyr::filter(n > 1L) %>%
    dplyr::pull(var_name_target)

  if (length(duplicates) > 0L) {
    stop(
      paste0(
        "The crosstable '", deparse(substitute(ctable)),
        "' has the following non-unique target variables: ",
        paste(unique(duplicates), collapse = ", "),
        "."
      ),
      call. = FALSE
    )
  }

  TRUE
}

#' Create a crosswalk table
#'
#' Create a crosswalk table from survey metadata containing source
#' variable names, value codes, labels and variable classes.
#'
#' @details
#' The target columns are initialized from the corresponding source
#' columns or assigned default values. They can be modified manually
#' in a spreadsheet or programmatically to specify harmonization
#' instructions.
#'
#' Character-coded value labels are not currently supported.
#'
#' @param metadata A metadata table created by [metadata_create()].
#'
#' @return
#' `crosswalk_table_create()` returns a tibble containing source
#' metadata and target columns for harmonization.
#'
#' `is.crosswalk_table()` returns `TRUE` if the table is valid
#' and raises an error otherwise.
#'
#' @family harmonization functions
#' @export
crosswalk_table_create <- function(metadata) {
  if (!is.data.frame(metadata)) {
    stop(
      "Parameter 'metadata' must be a data frame object.",
      call. = FALSE
    )
  }

  if (nrow(metadata) == 0L) {
    stop(
      "The 'metadata' data frame must have at least one row.",
      call. = FALSE
    )
  }

  compulsory_columns <- c(
    "filename", "id", "var_name_orig", "labels"
  )

  missing_columns <- setdiff(
    compulsory_columns, names(metadata)
  )

  if (length(missing_columns) > 0L) {
    stop(
      paste0(
        "The 'metadata' data frame has missing columns: ",
        paste(missing_columns, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  fn_labels <- function(x) {
    # Prevent destructive conversion of character-coded values.
    if (!is.na(x$labels) &&
      is.character(unlist(x$labels))) {
      stop(
        paste0(
          "Character value codes are not supported by ",
          "crosswalk_table_create(): survey '", x$id,
          "', variable '", x$var_name_orig, "'."
        ),
        call. = FALSE
      )
    }

    if (is.na(x$labels)) {
      # The variable is not labelled.
      label_length <- 1L

      tibble::tibble(
        id = rep(unique(x$id), label_length),
        filename = rep(unique(x$filename), label_length),
        var_name_orig = rep(x$var_name_orig, label_length),
        var_name_target = rep(x$var_name_orig, label_length),
        val_numeric_orig = NA_real_,
        val_numeric_target = NA_real_,
        val_label_orig = NA_character_,
        val_label_target = NA_character_,
        class_orig = rep(unique(x$class_orig), label_length),
        class_target = rep(unique(x$class_orig), label_length)
      )
    } else {
      label_length <- length(unlist(x$labels))

      tmp <- tibble::tibble(
        id = rep(unique(x$id), label_length),
        filename = rep(unique(x$filename), label_length),
        var_name_orig = rep(x$var_name_orig, label_length),
        var_name_target = rep(x$var_name_orig, label_length),
        val_numeric_orig = as.numeric(unlist(x$labels)),
        val_numeric_target = as.numeric(unlist(x$labels)),
        val_label_orig = as.character(
          vapply(x$labels, names, character(label_length))
        ),
        val_label_target = as.character(
          vapply(x$labels, names, character(label_length))
        )
      )

      if ("na_labels" %in% names(x)) {
        na_labels <- names(unlist(x$na_labels))

        tmp$na_label_orig <- ifelse(
          tmp$val_label_orig %in% na_labels,
          tmp$val_label_orig,
          NA_character_
        )
        tmp$na_label_target <- tmp$na_label_orig

        tmp$na_numeric_orig <- ifelse(
          tmp$val_label_orig %in% na_labels,
          tmp$val_numeric_orig,
          NA_real_
        )
        tmp$na_numeric_target <- tmp$na_numeric_orig
      } else {
        tmp$na_label_orig <- NA_character_
        tmp$na_label_target <- NA_character_
        tmp$na_numeric_orig <- NA_character_
        tmp$na_numeric_target <- NA_real_
      }

      if ("var_label_orig" %in% names(x)) {
        tmp$var_label_orig <- x$var_label_orig
        tmp$var_label_target <- tmp$var_label_orig
      } else {
        tmp$var_label_orig <- NA_character_
        tmp$var_label_target <- NA_character_
      }

      if ("class_orig" %in% names(x)) {
        tmp <- tmp %>%
          dplyr::left_join(
            x %>%
              dplyr::select(
                dplyr::all_of(c("var_name_orig", "class_orig"))
              ),
            by = "var_name_orig"
          )

        tmp$class_target <- dplyr::case_when(
          tmp$class_orig %in% c("numeric", "character") ~
            tmp$class_orig,
          TRUE ~ "factor"
        )
      } else {
        tmp$class_orig <- NA_character_
        tmp$class_target <- NA_character_
      }

      tmp
    }
  }

  if (nrow(metadata) == 1L) {
    fn_labels(x = metadata[1, ])
  } else {
    ctable_list <- lapply(
      seq_len(nrow(metadata)),
      function(x) fn_labels(metadata[x, ])
    )

    suppressMessages(
      purrr::reduce(ctable_list, dplyr::full_join)
    )
  }
}


#' @rdname crosswalk_surveys
#' @importFrom dplyr bind_rows
#' @export
crosswalk <- function(survey_list,
                      crosswalk_table,
                      na_values = NULL) {
  crosswalked <- crosswalk_surveys(
    survey_list = survey_list,
    crosswalk_table = crosswalk_table,
    na_values = na_values
  )

  dplyr::bind_rows(crosswalked)
}
