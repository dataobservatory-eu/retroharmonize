#' Create a survey codebook
#'
#' Expand survey metadata into a long-format codebook of value labels.
#'
#' `create_codebook()` returns a tidy data frame describing labelled
#' survey variables and their associated value labels. Each row
#' corresponds to a value label, classified as valid or missing.
#' Unlabelled numeric and character variables are excluded.
#'
#' @param metadata A metadata table created by [metadata_create()].
#' @param survey A survey object of class `survey` or `survey_df`.
#'   If supplied, metadata is generated using [metadata_create()].
#'
#' @return A data frame with one row per value label, including:
#'
#' - Survey identifiers (`id`, `filename`).
#' - Original variable names and labels.
#' - Original value codes and labels, represented as character vectors.
#' - Label range (`"valid"` or `"missing"`).
#' - Summary counts of value labels.
#'
#' Additional user-defined metadata columns are preserved.
#'
#' @details
#' If both `metadata` and `survey` are supplied, `survey` takes
#' precedence.
#'
#' For multiple surveys, use [codebook_surveys_create()].
#'
#' @seealso [metadata_create()], [codebook_surveys_create()]
#' @family metadata functions
#'
#' @examples
#' survey <- read_rds(
#'   system.file("examples", "ZA7576.rds", package = "retroharmonize")
#' )
#'
#' cb <- create_codebook(survey = survey)
#' head(cb)
#'
#' examples_dir <- system.file("examples", package = "retroharmonize")
#' survey_files <- dir(
#'   examples_dir,
#'   pattern = "\\.rds$",
#'   full.names = TRUE
#' )
#'
#' example_surveys <- read_surveys(survey_paths = survey_files)
#'
#' head(codebook_surveys_create(example_surveys))
#' @md
#' @export
create_codebook <- function(metadata = NULL,
                            survey = NULL) {
  if (is.null(metadata) && is.null(survey)) {
    stop("Either 'metadata' or 'survey' must be supplied.", call. = FALSE)
  }

  if (is.survey(metadata) && is.null(survey)) {
    survey <- metadata
    warning(
      "A survey supplied as 'metadata' is treated as 'survey'.",
      call. = FALSE
    )
  }

  if (!is.null(survey)) {
    if (!is.survey(survey)) {
      stop(
        "'survey' must be a survey or survey_df object.",
        call. = FALSE
      )
    }

    metadata <- metadata_create(survey)
  }

  if (!inherits(metadata, "data.frame")) {
    stop("'metadata' must be a data frame.", call. = FALSE)
  }

  # Validate required metadata columns.
  metadata_names <- c(
    "filename", "id", "var_name_orig", "class_orig", "var_label_orig",
    "labels", "valid_labels", "na_labels", "na_range",
    "n_labels", "n_valid_labels", "n_na_labels"
  )

  missing_columns <- setdiff(metadata_names, names(metadata))

  if (length(missing_columns) > 0L) {
    stop(
      paste0(
        "Missing metadata columns: ",
        paste(missing_columns, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  # Preserve additional user-defined metadata.
  user_vars <- setdiff(names(metadata), c(metadata_names, "entry"))
  metadata$entry <- seq_len(nrow(metadata))

  user_data <- metadata %>%
    dplyr::select(dplyr::all_of(c("entry", user_vars)))

  # Identify supported labelled variables.
  label_types <- vapply(
    metadata$valid_labels,
    function(x) class(x)[1],
    character(1)
  )

  metadata_labelled <- metadata %>%
    dplyr::filter(
      grepl("labelled", class_orig),
      label_types %in% c("numeric", "character")
    )

  # Return a correctly structured empty codebook if necessary.
  if (nrow(metadata_labelled) == 0L) {
    return(
      tibble::tibble(
        entry = integer(),
        id = character(),
        filename = character(),
        var_name_orig = character(),
        var_label_orig = character(),
        val_code_orig = character(),
        val_label_orig = character(),
        label_range = character(),
        na_range = character(),
        n_labels = numeric(),
        n_valid_labels = numeric(),
        n_na_labels = numeric()
      ) %>%
        dplyr::left_join(user_data[0, ], by = "entry")
    )
  }

  # Expand numeric and character labels separately to avoid
  # incompatible types during unnesting.
  codebook_parts <- lapply(
    c("numeric", "character"),
    function(label_type) {
      selection <- metadata_labelled[
        vapply(
          metadata_labelled$valid_labels,
          function(x) class(x)[1] == label_type,
          logical(1)
        ), ,
        drop = FALSE
      ]

      if (nrow(selection) == 0L) {
        return(NULL)
      }

      expand_codebook_labels(selection)
    }
  )

  # Combine expanded labels and restore variable-level metadata.
  dplyr::bind_rows(codebook_parts) %>%
    dplyr::arrange(entry, val_code_orig) %>%
    dplyr::left_join(
      metadata %>%
        dplyr::select(dplyr::all_of(c(
          "entry", "id", "filename", "na_range",
          "n_labels", "n_valid_labels", "n_na_labels",
          user_vars
        ))),
      by = c("entry", "id", "filename")
    )
}


#' Expand valid and missing value labels
#'
#' Expand metadata containing a homogeneous value-code type into
#' a long-format codebook. Numeric and character codes are converted
#' to character vectors before the results are combined.
#'
#' @param metadata A metadata table containing labelled variables
#'   with compatible value-code types.
#'
#' @return A data frame containing valid and missing value labels.
#' @keywords internal
#' @noRd
expand_codebook_labels <- function(metadata) {
  identifier_columns <- c(
    "entry", "id", "filename", "var_name_orig", "var_label_orig"
  )

  valid_labels <- metadata %>%
    dplyr::select(dplyr::all_of(c(
      identifier_columns, "valid_labels"
    ))) %>%
    tidyr::unnest_longer(
      valid_labels,
      values_to = "val_code_orig",
      indices_to = "val_label_orig"
    ) %>%
    dplyr::mutate(
      val_code_orig = as.character(val_code_orig),
      val_label_orig = as.character(val_label_orig),
      label_range = "valid"
    )

  missing_labels <- metadata %>%
    dplyr::select(dplyr::all_of(c(
      identifier_columns, "na_labels"
    ))) %>%
    tidyr::unnest_longer(
      na_labels,
      values_to = "val_code_orig",
      indices_to = "val_label_orig"
    ) %>%
    dplyr::filter(!is.na(val_code_orig)) %>%
    dplyr::mutate(
      val_code_orig = as.character(val_code_orig),
      val_label_orig = as.character(val_label_orig),
      label_range = "missing"
    )

  dplyr::bind_rows(valid_labels, missing_labels)
}


#' @rdname create_codebook
#' @param waves Deprecated alias for `survey_list`.
#' @export
codebook_waves_create <- function(waves) {
  .Deprecated(
    new = "codebook_surveys_create",
    msg = paste(
      "codebook_waves_create() is deprecated;",
      "use codebook_surveys_create() instead."
    )
  )

  codebook_surveys_create(survey_list = waves)
}


#' @rdname create_codebook
#' @param survey_list A list of `survey` or `survey_df` objects.
#'
#' @examples
#' \donttest{
#' examples_dir <- system.file("examples", package = "retroharmonize")
#' survey_files <- dir(
#'   examples_dir,
#'   pattern = "\\.rds$", full.names = TRUE
#' )
#'
#' example_surveys <- read_surveys(
#'   survey_files,
#'   save_to_rds = FALSE
#' )
#'
#' codebook_surveys_create(example_surveys)
#' }
#' @export
codebook_surveys_create <- function(survey_list) {
  if (!inherits(survey_list, "list")) {
    stop("'survey_list' must be a list of surveys.", call. = FALSE)
  }

  if (!all(vapply(survey_list, is.survey, logical(1)))) {
    stop(
      "Every element of 'survey_list' must be a survey or survey_df object.",
      call. = FALSE
    )
  }

  codebook_list <- lapply(
    survey_list,
    function(x) create_codebook(survey = x)
  )

  do.call(rbind, codebook_list)
}
