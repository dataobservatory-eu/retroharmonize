#' Convert a labelled vector to a labelled survey vector
#'
#' Convert a haven-labelled vector while preserving its variable
#' label, value labels and missing value definitions.
#'
#' @param x A vector inheriting from `haven_labelled`.
#' @param id The survey identifier.
#'
#' @return A labelled_spss_survey vector.
#' @family type conversion functions
#' @export
as_labelled_spss_survey <- function(x, id) {
  if (!inherits(x, "haven_labelled")) {
    stop(
      paste0(
        deparse(substitute(x)),
        " should be a haven_labelled or a class ",
        "that inherits its labels."
      ),
      call. = FALSE
    )
  }

  labelled_spss_survey(
    x = vctrs::vec_data(x),
    labels = labelled::val_labels(x),
    label = labelled::var_label(x),
    na_values = labelled::na_values(x),
    na_range = labelled::na_range(x),
    name_orig = deparse(substitute(x)),
    id = id
  )
}
