#' Test for an SPSS-labelled vector
#'
#' Determine whether an object inherits from the
#' `haven_labelled_spss` class.
#'
#' @param x An R object.
#'
#' @return A logical scalar.
#' @keywords internal
#' @noRd
is.labelled_spss <- function(x) {
  inherits(x, "haven_labelled_spss")
}


#' Test for a labelled vector
#'
#' Determine whether an object inherits from the
#' `haven_labelled` class, including its subclasses.
#'
#' @param x An R object.
#'
#' @return A logical scalar.
#' @keywords internal
#' @noRd
is.labelled <- function(x) {
  inherits(x, "haven_labelled")
}
