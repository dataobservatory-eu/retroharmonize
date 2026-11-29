#' Print text followed by a newline
#'
#' Concatenate supplied values without a separator and
#' print the resulting text followed by a newline.
#'
#' @param ... Values passed to [base::paste0()].
#'
#' @return Invisibly returns NULL. Called for its side effect.
#' @keywords internal
#' @noRd
cat_line <- function(...) {
  cat(paste0(..., "\n", collapse = ""))
}
