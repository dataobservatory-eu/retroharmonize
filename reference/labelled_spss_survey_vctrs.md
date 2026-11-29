# Type and casting methods for labelled survey vectors

Internal
[vctrs::vctrs-package](https://vctrs.r-lib.org/reference/vctrs-package.html)
methods defining how `retroharmonize_labelled_spss_survey` vectors
interact with base vectors and with other labelled survey vectors during
concatenation, binding, and coercion.

## Usage

``` r
# S3 method for class 'retroharmonize_labelled_spss_survey.double'
vec_ptype2(x, y, ...)

# S3 method for class 'double.retroharmonize_labelled_spss_survey'
vec_ptype2(x, y, ...)

# S3 method for class 'integer.retroharmonize_labelled_spss_survey'
vec_ptype2(x, y, ...)

# S3 method for class 'retroharmonize_labelled_spss_survey.integer'
vec_ptype2(x, y, ...)

# S3 method for class 'double.retroharmonize_labelled_spss_survey'
vec_cast(x, to, ...)

# S3 method for class 'integer.retroharmonize_labelled_spss_survey'
vec_cast(x, to, ...)

# S3 method for class 'character.retroharmonize_labelled_spss_survey'
vec_cast(x, to, ...)
```

## Details

Type compatibility between labelled survey vectors requires:

- The presence of value labels in both vectors.

- Identical sets of labelled value codes.

- Identical sets of value labels.

- Identical associations between value codes and their labels,
  irrespective of their ordering.

- Compatible user-defined missing values (`na_values`).

- Compatible user-defined missing-value ranges (`na_range`).

Incompatible vectors raise a vctrs type error. Differences in value
coding or labelling must be resolved through harmonisation before the
vectors can be combined.

When determining a common type for labelled survey vectors, the methods
also retain source-specific historical attributes for subsequent
documentation of the harmonisation process.

Combining labelled survey vectors with base numeric vectors produces a
base double type. Casting to a base type does not preserve
survey-specific metadata.

These methods are part of the internal type system and are not intended
to be called directly by users.

## See also

[`labelled_spss_survey()`](https://ropengov.github.io/retroharmonize/reference/labelled_spss_survey.md),
[`vctrs::vec_ptype2()`](https://vctrs.r-lib.org/reference/vec_ptype2.html),
[`vctrs::vec_cast()`](https://vctrs.r-lib.org/reference/vec_cast.html)
