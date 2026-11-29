# retroharmonize development version

### Bug fixes and reliability improvements

* Fixed detection of incompatible code–label mappings in
  `labelled_spss_survey` vectors.
* Crosswalk execution now uses exact value-label matching
  instead of regular expressions.
* Crosswalk execution now rejects ambiguous source value
  labels associated with multiple original codes.
* Added source code–label validation and improved error
  diagnostics in `crosswalk_surveys()`.
* Replaced implicit joins with explicit row binding in
  `crosswalk()`.
* Prevented destructive numeric coercion of character-coded
  value labels in `crosswalk_table_create()`.
* Added detection of contradictory value mappings in
  `is.crosswalk_table()`.
* Fixed the return type of `crosswalk()` to consistently
  return a data frame, including for single-survey inputs.
  Previously, single-survey inputs returned a list.
* Improved `create_codebook()` and `codebook_surveys_create()`
  to support both `survey` and `survey_df` objects.
* Simplified codebook creation, removed duplicated label
  processing and replaced assertthat validation with base R.
* Improved empty metadata handling and restored delegation
  in the deprecated `codebook_waves_create()` wrapper.
* Centralized internal survey identifier retrieval for
  `survey` and `survey_df` objects.
* Improved survey list validation and diagnostics for
  missing, malformed, or duplicate IDs and filenames.
* Simplified validation logic and reduced reliance on
  assertthat.
* Improved diagnostics for invalid survey identifiers,
  missing survey files and malformed harmonization mappings.
* Added comprehensive unit tests for internal validation
  functions and survey identifier retrieval.
* Refactored `subset_surveys()` and its internal helpers.
* Fixed incorrect survey selection when crosswalk rows
  differ from the ordering of supplied surveys.
* Restored file-based subsetting without a crosswalk table.
* Fixed default variable selection and custom observation
  identifier handling.
* Improved preservation of survey metadata and consistency
  of exported filenames.
* Fixed `remove_na_range()` to preserve missing value
  definitions whenever observations fall within the
  defined missing value interval.
* Fix labelled vector concatenation and remove obsolete 
  conversion helper.
* Refactored `metadata_create()` and
  `metadata_survey_create()` to simplify metadata extraction
  and remove the dependency on assertthat in these functions.
* Fixed incorrect variable label alignment and missing
  survey identifier handling.
* Preserved value code-label associations and original
  value code types during metadata extraction.
* Corrected the classification of value labels within
  user-defined missing value ranges.
* Standardized metadata list columns across labelled,
  unlabelled and empty surveys.
* Fixed file path delegation and the deprecated
  `metadata_waves_create()` wrapper.
* Expanded regression tests for metadata extraction,
  including compatibility with both survey classes
* Improved `read_surveys()` to accept both import function
  names and function objects, including custom importers.
* Fixed forwarding of survey identifiers, DOIs and additional
  import arguments.
* Added validation of identifier and DOI vector lengths,
  preserving metadata alignment when missing files are excluded.
* Made file extension detection case-insensitive and improved
  import error diagnostics.
* Removed the `assertthat` dependency from `read_surveys.R`.
* Fixed `document_surveys()` to respect custom import functions
  and correctly report import progress.
* Fixed delegation in the deprecated `document_waves()` wrapper.
* Modernized documentation and substantially extended regression
  test coverage for survey import and documentation.
* Consolidated structural validation of value harmonization
  mappings and retained target code–label consistency checks.
* Replaced deprecated `distinct_all()` calls with `distinct()`.
* Removed the remaining `assertthat` assertions from crosswalk
  construction and value harmonization.
* Extended regression tests for invalid mappings, many-to-one
  recoding and data frame mapping specifications

Added regression tests for all six improvements. Public
function signatures remain unchanged, and no new package
dependencies were introduced.


# retroharmonize 0.2.8

* Improved S3 class implementations and method consistency.
* Revised unit tests for S3 methods, including arithmetic
  operations and snapshot tests.
* Improved code readability and documentation.
* Updated spelling exceptions and addressed CRAN submission
  requirements.

# retroharmonize 0.2.7
* Due to an archived dependency, the package was temporary archived on CRAN, this
is a candidate to bring it back.
* Dependencies were modernised.
* Unit test were updated, extended, and some small (earlier not flagged) edge 
cases better handled.
* No change in the function API.

# retroharmonize 0.2.6
* Various improvements due to extensive testing and feedback. No change in 
the API.

# retroharmonize 0.2.5
* Unified function interface and parameter names.
* This development version has a few known 
[issues]( https://github.com/dataobservatory-eu/retroharmonize/issues).

# retroharmonize 0.2.3
* New long form documentation.
* `metadata_surveys_create()` will take now either a list of surveys, or 
file names of saved surveys.

# retroharmonize 0.2.2
* All functions containing 'wave' in the name are deprecated.  Survey 'waves' 
are renamed to 'survey_list', because 'waves' is used in Eurobarometer and a 
more generic and standardized interface was built.

# retroharmonize 0.2.0
* Several documentation good practices. (Thanks for the contribution 
from [\@dieghernan](https://github.com/dieghernan)).
* The former *create_codebook()* function is now `create_codebook()` for
naming consistency.

# retroharmonize 0.1.9
* New function `read_dta()` for importing STATA files.

# retroharmoinze 0.1.18
* New functions `codebook_create()` and `codebook_waves_create()`
* Improved `retroharmonize_labelled_spss_survey()` `summary` method.
* Much exception handling included in the import file (discovered problems with Caucasus Barometer files.)
* Sometimes `haven::read_spss()` reads columns as labelled, even though they do not have a single label. In class `survey()` we convert them back to numeric or character types.

# retroharmoinze 0.1.17
* Released on CRAN. (Date: 2021-06-27)

# retroharmoinze 0.1.16
* Package moved to [rOpenGov]( https://github.com/dataobservatory-eu/retroharmonize/).
* [Arab Barometer](https://retroharmonize.dataobservatory.eu/articles/arabbarometer.html) tutorial vignette.
* Transition to tidyverse 1.0+ with using the rlang `.data` pronoun, etc.
* Bug fix in `harmonize_waves()`: Date types are now correctly harmonized.
* We started building an experimental APIs data is running regions regularly and 
improving known statistical data sources.

# retroharmoinze 0.1.15
* Documentation improvements.
* A new function, `harmonize_var_names()`, helps to systematically rename variables in a list of surveys. Conventional names to keep are returned by `suggest_permanent_names()`, and the helper function `suggest_var_names()` provides a simple wrapper around `var_label_normalize()` and `suggest_permanent_names()`.
* A new function, `subset_waves()`, helps to subset a wave of surveys.

# retroharmoinze 0.1.14
* `harmonize_values()` now accepts perl-like regex.

# retroharmonize 0.1.13
* In the examples that use file operations, dontrun{} replaced by donttest{}. 
* This is the first released version on CRAN.

# retroharmonize 0.1.12
retroharmonize 0.1.6-0.1.12 are making the package ready for CRAN release.

# retroharmonize 0.1.5
* retroharmonize 0.1.1-0.1.5 are not intended for release, they contain numerous 
development stages of a new package.

# retroharmonize 0.1.0
* Added a `NEWS.md` file to track changes to the package.
* Class definition and description.
