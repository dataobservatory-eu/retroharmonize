#' Concatenate compatible labelled vectors
#'
#' Concatenate two labelled vectors with compatible classes,
#' value labels and missing value definitions.
#'
#' @details
#' Value code-label associations and missing value definitions
#' must be equivalent. Their ordering may differ.
#'
#' If variable labels differ, the label of `x` takes precedence
#' and a warning is issued. If only one variable label is
#' available, that label is retained.
#'
#' Survey identifiers and compatible survey-specific metadata
#' are retained.
#'
#' @param x A labelled vector.
#' @param y A labelled vector of the same class as `x`.
#'
#' @return A concatenated labelled vector.
#' @family joining functions
#' @examples
#' x <- haven::labelled_spss(
#'   c(1, 2, 99),
#'   labels = c(yes = 1, no = 2, missing = 99),
#'   na_values = 99,
#'   label = "Survey question"
#' )
#'
#' y <- haven::labelled_spss(
#'   c(2, 1),
#'   labels = c(yes = 1, no = 2, missing = 99),
#'   na_values = 99,
#'   label = "Survey question"
#' )
#'
#' concatenate(x, y)
#' @export
concatenate <- function(x, y) {
  validate_concatenate(x, y)

  label_x <- labelled::var_label(x)
  label_y <- labelled::var_label(y)

  if (is.null(label_x) && !is.null(label_y)) {
    warning(
      "The variable label of y <",
      label_y,
      "> will be used as variable label.",
      call. = FALSE
    )

    label_x <- label_y
  } else if (!is.null(label_x) && is.null(label_y)) {
    warning(
      "The variable label of x <",
      label_x,
      "> will be used as variable label.",
      call. = FALSE
    )
  } else if (!identical(label_x, label_y)) {
    warning(
      "The variable labels are not the same, <",
      label_x,
      "> of x will be used.",
      call. = FALSE
    )
  }

  result <- joining_attributes(x, y)
  attr(result, "label") <- label_x

  result
}

#' Validate compatibility of labelled vectors
#'
#' Check that two labelled vectors have compatible classes,
#' value code-label associations and missing value definitions.
#'
#' Variable labels are not checked because differences in
#' variable labels are resolved by [concatenate()].
#'
#' @inheritParams concatenate
#'
#' @return Invisibly returns TRUE if validation succeeds.
#'   Otherwise, raises an informative error.
#' @keywords internal
#' @noRd
validate_concatenate <- function(x, y) {
  if (!is.labelled(x) || !is.labelled(y)) {
    stop(
      "Both arguments must be labelled.",
      call. = FALSE
    )
  }

  if (!identical(class(x), class(y))) {
    stop(
      "The classes of x and y must be equal.",
      call. = FALSE
    )
  }

  labels_x <- labelled::val_labels(x)
  labels_y <- labelled::val_labels(y)

  if (length(labels_x) > 0L) {
    labels_x <- labels_x[order(labels_x, names(labels_x))]
  }

  if (length(labels_y) > 0L) {
    labels_y <- labels_y[order(labels_y, names(labels_y))]
  }

  if (!identical(labels_x, labels_y)) {
    stop(
      "The value code-label mappings must be equal.",
      call. = FALSE
    )
  }

  if (!setequal(
    labelled::na_values(x),
    labelled::na_values(y)
  )) {
    stop(
      "The na_values attribute must be equal.",
      call. = FALSE
    )
  }

  if (!identical(
    labelled::na_range(x),
    labelled::na_range(y)
  )) {
    stop(
      "The na_range attribute must be equal.",
      call. = FALSE
    )
  }

  invisible(TRUE)
}

#' Concatenate observations and compatible attributes
#'
#' Combine the underlying observations of two compatible
#' labelled vectors. Preserve their shared metadata and
#' survey-specific attributes.
#'
#' @inheritParams concatenate
#'
#' @return A concatenated labelled vector.
#' @keywords internal
#' @noRd
joining_attributes <- function(x, y) {
  attributes_x <- attributes(x)
  attributes_y <- attributes(y)

  result <- vctrs::vec_c(
    vctrs::vec_data(x),
    vctrs::vec_data(y)
  )

  # Preserve compatible semantic attributes from x.
  semantic_attributes <- c(
    "class",
    "labels",
    "label",
    "na_values",
    "na_range"
  )

  for (attribute_name in semantic_attributes) {
    attr(result, attribute_name) <-
      attributes_x[[attribute_name]]
  }

  # Preserve survey identifiers.
  attr(result, "id") <- unique(c(
    attributes_x[["id"]],
    attributes_y[["id"]]
  ))

  # Structural and semantic attributes are handled separately.
  excluded_attributes <- c(
    semantic_attributes,
    "id",
    "names",
    "dim",
    "dimnames"
  )

  metadata_names <- setdiff(
    union(names(attributes_x), names(attributes_y)),
    excluded_attributes
  )

  for (attribute_name in metadata_names) {
    value_x <- attributes_x[[attribute_name]]
    value_y <- attributes_y[[attribute_name]]

    if (is.null(value_x)) {
      attr(result, attribute_name) <- value_y
    } else if (is.null(value_y)) {
      attr(result, attribute_name) <- value_x
    } else if (identical(value_x, value_y)) {
      attr(result, attribute_name) <- value_x
    } else {
      stop(
        paste0(
          "Incompatible metadata attribute: ",
          attribute_name
        ),
        call. = FALSE
      )
    }
  }

  result
}
