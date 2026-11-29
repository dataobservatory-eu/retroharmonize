#' Harmonize values and labels of labelled vectors
#'
#' @description
#' Convert heterogeneous labelled survey vectors into a harmonized
#' representation with standardized value labels, numeric codes,
#' and missing value definitions.
#'
#' @details
#' The harmonization rules supplied through `harmonize_labels`
#' must contain three elements:
#'
#' - `from`: regular expressions matching original value labels.
#' - `to`: harmonized value labels.
#' - `numeric_values`: harmonized numeric codes.
#'
#' Matching is case-insensitive. Periods and parentheses are
#' removed before matching.
#'
#' For exact value-label mappings defined in a crosswalk table,
#' use [crosswalk_surveys()].
#'
#' @param x A labelled survey vector.
#' @param harmonize_label Optional harmonized variable label.
#'   Defaults to the original variable label.
#' @param harmonize_labels A list or data frame containing
#'   `from`, `to`, and `numeric_values`.
#' @param na_values Named numeric vector defining harmonized
#'   user-defined missing values.
#' @param na_range Reserved for compatibility with the original
#'   interface. The source vector's missing-value range is retained.
#' @param id Survey identifier. If `NULL`, inherit the identifier
#'   from `x`, when available.
#' @param name_orig Reserved for compatibility with the original
#'   interface. The original object name is derived from `x`.
#' @param remove Optional regular expression identifying characters
#'   to remove before matching.
#' @param perl Logical. Use Perl-compatible regular expressions
#'   during preliminary label matching.
#'
#' @return A `retroharmonize_labelled_spss_survey` vector containing
#'   harmonized values, labels, missing value definitions, and
#'   source-specific coding metadata.
#'
#' @seealso [crosswalk_surveys()], [harmonize_var_names()]
#' @family harmonization functions
#'
#' @examples
#' var1 <- labelled::labelled_spss(
#'   x = c(1, 0, 1, 8, 9),
#'   labels = c(
#'     "TRUST" = 1,
#'     "NOT TRUST" = 0,
#'     "DON'T KNOW" = 8,
#'     "INAP. HERE" = 9
#'   ),
#'   na_values = c(8, 9)
#' )
#'
#' harmonize_values(
#'   var1,
#'   harmonize_labels = list(
#'     from = c("^trust", "^not", "^don", "^inap"),
#'     to = c("trust", "not_trust", "do_not_know", "inap"),
#'     numeric_values = c(1, 0, 99997, 99999)
#'   ),
#'   na_values = c("do_not_know" = 99997, "inap" = 99999)
#' )
#'
#' @importFrom dplyr arrange distinct filter if_else
#' @importFrom dplyr left_join mutate select
#' @importFrom haven labelled_spss
#' @importFrom labelled labelled na_range na_values
#' @importFrom labelled to_character val_labels var_label
#' @importFrom rlang .data set_names
#' @importFrom tibble as_tibble tibble
#' @importFrom tidyselect all_of
#' @md
#' @export
harmonize_values <- function(
  x,
  harmonize_label = NULL,
  harmonize_labels = NULL,
  na_values = c(
    "do_not_know" = 99997,
    "declined" = 99998,
    "inap" = 99999
  ),
  na_range = NULL,
  id = "survey_id",
  name_orig = NULL,
  remove = NULL,
  perl = FALSE
) {
  harmonize_values_internal(
    x = x,
    harmonize_label = harmonize_label,
    harmonize_labels = harmonize_labels,
    na_values = na_values,
    na_range = na_range,
    id = id,
    name_orig = name_orig,
    remove = remove,
    perl = perl,
    fixed = FALSE,
    original_x_name = deparse(substitute(x))
  )
}


#' Internal implementation of value harmonization
#'
#' @description
#' Shared implementation of regex-based value harmonization and
#' exact value-label matching for crosswalk execution.
#'
#' @inheritParams harmonize_values
#' @param fixed Logical. If `TRUE`, match complete value labels
#'   exactly, preserving case and punctuation. If `FALSE`, use
#'   historical regular-expression matching and normalization.
#' @param original_x_name Character representation of the original
#'   input expression, used for provenance metadata.
#'
#' @return A harmonized labelled survey vector.
#' @keywords internal
#' @noRd
harmonize_values_internal <- function(
  x,
  harmonize_label = NULL,
  harmonize_labels = NULL,
  na_values = c(
    "do_not_know" = 99997,
    "declined" = 99998,
    "inap" = 99999
  ),
  na_range = NULL,
  id = "survey_id",
  name_orig = NULL,
  remove = NULL,
  perl = FALSE,
  fixed = FALSE,
  original_x_name = deparse(substitute(x))
) {
  if (!is.null(harmonize_labels)) {
    validate_harmonize_labels(harmonize_labels)
    validate_target_codes(harmonize_labels)
  }

  if (is.null(na_values)) input_na_values <- NULL

  if (is.null(na_values)[1] | is.na(na_values)[1]) {
    if ("na_values" %in% names(harmonize_labels)) {
      input_na_values <- na_values
      harmonize_labels <- harmonize_labels[
        c("from", "to", "numeric_values")
      ]
    }
  } else {
    input_na_values <- na_values
    harmonize_labels <- harmonize_labels[
      c("from", "to", "numeric_values")
    ]
  }

  if (is.null(id)) {
    if (!is.null(attr(x, "id"))) {
      id <- attr(x, "id")
    } else {
      id <- "unknown"
    }
  }

  # Harmonize variable labels.
  if (is.null(harmonize_label)) {
    harmonize_label <- labelled::var_label(x)
  }

  if (is.null(harmonize_label)) {
    harmonize_label <- original_x_name
  }

  if (!is.null(harmonize_labels)) {
    harmonize_labels <- tibble::as_tibble(harmonize_labels) %>%
      select(all_of(c("from", "to", "numeric_values")))
  }

  original_values <- tibble::tibble(
    x = vctrs::vec_data(x)
  )

  original_values$orig_labels <- if_else(
    condition = original_values$x %in% labelled::val_labels(x),
    true = as_character(x),
    false = NA_character_
  )

  if (!fixed && !is.null(remove)) {
    harmonize_labels$from <- gsub(
      remove, "", harmonize_labels$from
    )

    original_values$orig_labels <- gsub(
      remove, "", original_values$orig_labels
    )
  }

  if (is.na_range_to_values(x)) {
    x <- na_range_to_values(x)
  }

  # Match original value labels.
  if (!is.null(harmonize_labels)) {
    # Historical normalization applies only to regex matching.
    if (!fixed) {
      condition_string <- tolower(
        gsub("\\.|\\(|\\)", "", harmonize_labels$from)
      )

      codebook_string <- tolower(
        gsub("\\.|\\(|\\)", "", original_values$orig_labels)
      )

      original_values$orig_labels <- if_else(
        condition = grepl(
          paste(condition_string, collapse = "|"),
          codebook_string,
          perl = perl
        ),
        true = codebook_string,
        false = ""
      )
    }

    code_table <- dplyr::distinct(original_values)
    str <- code_table$orig_labels
    code_table$new_labels <- NA_character_
    code_table$new_values <- NA_real_

    for (o in seq_along(harmonize_labels$from)) {
      if (fixed) {
        matched <- which(
          str == harmonize_labels$from[o]
        )
      } else {
        from_string <- tolower(
          gsub("\\.|\\(|\\)", "", harmonize_labels$from[o])
        )

        matched <- which(grepl(from_string, str))
      }

      code_table$new_labels[matched] <-
        harmonize_labels$to[o]

      code_table$new_values[matched] <-
        harmonize_labels$numeric_values[o]
    }

    code_table$original_values <- NULL
  } else {
    # No explicit harmonization rules supplied.
    code_table <- get_labelled_attributes(x)
    na_labels <- names(na_values)

    if (length(na_labels) > 0) {
      potential_na_values <- sapply(
        na_labels,
        function(x) paste0("^", x, "|", x)
      )

      na_regex <- sapply(
        potential_na_values,
        function(s) {
          grepl(
            s,
            val_label_normalize(code_table$new_labels),
            perl = perl
          )
        }
      )

      for (c in seq_along(na_labels)) {
        code_table$new_labels[which(na_regex[, c])] <-
          na_labels[c]
      }
    }
  }

  code_table <- code_table %>%
    distinct() %>%
    dplyr::arrange(.data$new_values)

  new_value_table <- original_values %>%
    dplyr::left_join(
      code_table,
      by = c("x", "orig_labels")
    ) %>%
    dplyr::mutate(
      new_values = if_else(
        condition = is.na(.data$new_labels),
        true = x,
        false = .data$new_values
      )
    ) %>%
    dplyr::arrange(.data$new_values)

  # Define missing values.
  new_na_values <- input_na_values

  # Define harmonized value-label pairs.
  new_labelling <- new_value_table %>%
    dplyr::distinct(.data$new_values, .data$new_labels)

  new_labels <- new_labelling$new_values
  names(new_labels) <- new_labelling$new_labels

  new_labelling <- new_labelling %>%
    mutate(
      new_labels = ifelse(
        is.na(.data$new_labels),
        ifelse(
          .data$new_values %in% input_na_values,
          names(input_na_values),
          .data$new_labels
        ),
        .data$new_labels
      )
    )

  # Define original labelling.
  original_labelling <- new_value_table %>%
    dplyr::distinct(.data$new_values, .data$orig_labels)

  original_labels <- original_labelling$new_values
  names(original_labels) <- original_labelling$orig_labels

  # Define original numeric coding.
  original_numerics <- new_value_table %>%
    dplyr::distinct(.data$new_values, .data$x)

  original_numeric_values <- original_numerics$new_values
  names(original_numeric_values) <- original_numerics$x

  # Restore observation order.
  new_numerics <- tibble::tibble(
    x = original_values$x
  ) %>%
    dplyr::left_join(original_numerics, by = "x")

  return_value <- labelled_spss_survey(
    x = new_numerics$new_values,
    labels = labelled::val_labels(x),
    label = harmonize_label,
    na_values = labelled::na_values(x),
    na_range = labelled::na_range(x),
    id = id,
    name_orig = original_x_name
  )

  # Include target labels not observed in the source data.
  add_to_value_range <-
    !harmonize_labels$to %in% new_labelling$new_labels

  further_valid_labels <-
    harmonize_labels$numeric_values[add_to_value_range]

  names(further_valid_labels) <-
    harmonize_labels$to[add_to_value_range]

  new_valid_range_labels <- sort(
    c(
      new_labels,
      further_valid_labels,
      input_na_values[
        which(!input_na_values %in% new_labelling$new_labels)
      ]
    )
  )

  new_valid_range_labels_2 <-
    new_valid_range_labels[
      unique(names(new_valid_range_labels))
    ]

  new_valid_range_labels_3 <-
    new_valid_range_labels_2[
      !is.na(new_valid_range_labels_2)
    ]

  attr(return_value, "labels") <- new_valid_range_labels_3
  attr(return_value, "na_values") <- unique(new_na_values)

  attr(
    return_value,
    paste0(attr(return_value, "id"), "_values")
  ) <- original_numeric_values

  if (!inherits(return_value, "haven_labelled_spss")) {
    stop("Harmonization did not return a labelled SPSS vector.",
      call. = FALSE
    )
  }

  return_value
}


#' Validate target value code consistency
#'
#' @param label_list A structurally validated harmonization mapping.
#' @return Invisibly `TRUE`, or an error for inconsistent target codes.
#' @keywords internal
#' @noRd
validate_target_codes <- function(label_list) {
  ll <- tibble::as_tibble(
    label_list[c("from", "to", "numeric_values")]
  )

  for (l in unique(label_list$to)) {
    matched_numeric_value <- ll %>%
      dplyr::filter(.data$to == l) %>%
      dplyr::distinct(.data$to, .data$numeric_values) %>%
      dplyr::pull(.data$numeric_values)

    if (length(matched_numeric_value) != 1L) {
      stop(
        paste0(
          "in harmonized_list ", l,
          " is matched with multiple numeric values: <",
          paste(matched_numeric_value, collapse = ","), ">"
        ),
        call. = FALSE
      )
    }
  }

  invisible(TRUE)
}


#' Extract a labelled vector's original coding
#'
#' Create a table of distinct observed values and their labels,
#' initializing the target coding from the original coding.
#'
#' @param x A labelled vector.
#'
#' @return A tibble containing `x`, `new_values`, `orig_labels`,
#'   and `new_labels`.
#' @keywords internal
#' @importFrom tibble tibble
#' @importFrom dplyr distinct
#' @noRd
get_labelled_attributes <- function(x) {
  values <- vctrs::vec_data(x)
  labels <- as_character(x)

  tibble::tibble(
    x = values,
    new_values = values,
    orig_labels = labels,
    new_labels = labels
  ) %>%
    dplyr::distinct()
}
