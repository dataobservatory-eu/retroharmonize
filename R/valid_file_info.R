#' Validate a survey file and retrieve its metadata
#'
#' Check that the supplied path refers to an existing file
#' and retrieve its filesystem metadata.
#'
#' @param file A character scalar containing a file path.
#'
#' @return A data frame returned by [base::file.info()].
#' @keywords internal
#' @noRd
valid_file_info <- function(file) {
  if (!isTRUE(fs::is_file(file))) {
    stop(
      paste0("file='", file, "' is not a file. "),
      call. = FALSE
    )
  }

  file.info(file)
}
