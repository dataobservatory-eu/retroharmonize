#' Retrieve the operational survey identifier
#'
#' Retrieve the survey identifier used in harmonization workflows.
#' The legacy `id` attribute takes precedence over the dataset-level
#' `identifier` attribute to preserve backward compatibility.
#'
#' @param x A survey or survey_df object.
#'
#' @return A character scalar containing the survey identifier,
#'   or `NULL` if neither attribute is present.
#'
#' @keywords internal
#' @noRd
#' Retrieve the operational survey identifier
#'
#' Retrieve the identifier used in survey harmonization workflows.
#' Both legacy `survey` and newer `survey_df` objects store
#' this identifier in the `id` attribute.
#'
#' @param x A survey or survey_df object.
#'
#' @return A character scalar containing the survey identifier,
#'   or `NULL` if the attribute is absent.
#'
#' @keywords internal
#' @noRd
survey_id <- function(x) {
  attr(x, "id", exact = TRUE)
}
