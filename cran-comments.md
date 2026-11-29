## Test environments

- Local Windows 11, x86_64-w64-mingw32 (64-bit), R 4.6.1.

- GitHub Actions: Windows, macOS and Ubuntu.

## R CMD check results

0 errors \| 0 warnings \| 0 notes

## Release summary

Version 0.2.9 is a maintenance and reliability release.

The main improvements include:

- More reliable crosswalk validation and execution.

- Improved survey import, subsetting, metadata extraction and codebook 
  creation.

- Improved handling of labelled vectors and user-defined missing values.

- Removal of the `assertthat` and `glue` dependencies.

- Replacement of deprecated tidyverse operations.

- Modernized documentation and substantially expanded regression test 
 coverage.

No new package dependencies have been introduced.

## Additional information

The installed package size is approximately 5.4 MB, including 1.9 MB of 
example datasets.

The package contains small, permission-cleared subsets of 
real survey datasets used in examples, tests and vignettes. 
These datasets are necessary to demonstrate realistic survey harmonization 
workflows and have been included in CRAN releases since 2020.
