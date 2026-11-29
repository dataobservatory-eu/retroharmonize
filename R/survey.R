#' Create a survey data frame
#'
#' Store survey data in a tibble with a unique survey identifier,
#' source filename, and optional digital object identifier (DOI).
#'
#' @details
#' Survey objects can be created directly with this constructor.
#' More commonly, they are created by the import functions
#' [read_rds()], [read_spss()], [read_dta()], and [read_csv()],
#' or through the common import interface [read_surveys()].
#'
#' @param object A data frame or tibble containing the survey data.
#' @param id A unique identifier for the survey.
#' @param filename The name of the source file.
#' @param doi An optional digital object identifier (DOI).
#'
#' @return A tibble of class `survey` with survey-level metadata
#'   stored in the `id`, `filename`, and `doi` attributes.
#'
#' @family importing functions
#' @export
#'
#' @examples
#' example_survey <- survey(
#'   object = data.frame(
#'     rowid = 1:6,
#'     observations = runif(6)
#'   ),
#'   id = "example",
#'   filename = "no_file"
#' )
survey <- function(object = data.frame(),
                   id = "survey_id",
                   filename = NULL,
                   doi = NULL) {
  new_survey(object, id, filename, doi)
}



## Constructor for new survey, not to be exported ---------------------
#' @keywords internal
#' @importFrom tibble tibble
new_survey <- function(object = tibble::tibble(),
                       id = character(1),
                       filename = character(1),
                       doi = character(1)) {
  # See validation in validate_survey.R
  validate_survey(
    object = object,
    id = id,
    filename = filename,
    doi = doi
  )

  structure(object,
    id = id,
    filename = filename,
    doi = doi,
    class = c("survey", class(object))
  )
}


#' @rdname survey
#' @export
is.survey <- function(object) {
  inherits(object, "survey") | inherits(object, "survey_df")
}

#' @rdname survey_df
is.survey_df <- function(object) {
  inherits(object, "survey") | inherits(object, "survey_df")
}

#' @rdname survey
#' @param ... Arguments passed to summary method.
#' @importFrom tibble as_tibble
#' @importFrom dplyr bind_cols mutate_all all_of
#' @importFrom purrr set_names
#' @export
summary.survey <- function(object, ...) {
  if (!is.null(attr(object, "label"))) {
    cat(attr(object, "label"))
  }

  print(summary(tibble::as_tibble(object)))

  not_yet_implement <- function() {
    labelled_types <- names(object)[vapply(object, function(x) inherits(x, "haven_labelled"), logical(1))]
    not_labelled_types <- object[!names(object) %in% labelled_types]

    labelled_cols <- object %>%
      select(all_of(labelled_types))

    numeric_cols <- labelled_cols %>%
      set_names(paste0(names(labelled_cols), "_numeric")) %>%
      mutate_all(as_numeric)

    factor_cols <- labelled_cols %>%
      set_names(paste0(names(labelled_cols), "_factor")) %>%
      mutate_all(as_factor)

    object %>%
      select(-all_of(labelled_types)) %>%
      bind_cols(numeric_cols) %>%
      bind_cols(factor_cols) %>%
      as_tibble() %>%
      summary() %>%
      print()
  }
}
