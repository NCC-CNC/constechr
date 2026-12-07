# Per-layer statistics of an rij matrix

Computes statistics for each row (layer) of an rij matrix from its
stored values, without a dense copy, so they can be worked out for
national matrices with hundreds of millions of values. An rij matrix is
a sparse matrix of feature values: one row per feature (`i`), one column
per planning unit (`j`), as made by
[`prioritizr::rij_matrix()`](https://prioritizr.net/reference/rij_matrix.html)
or
[`read_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/read_rij_matrix.md).
The statistics over every column, zeros included, are those a GeoTIFF of
the layer over the planning units gives, so the sparse WTW inputs can
build the same metadata as the standard format (ADR 0031).

## Usage

``` r
rij_layer_stats(rij, max_values = 5)
```

## Arguments

- rij:

  The rij matrix: a `Matrix::dgCMatrix` with unique row names, one row
  per layer and one column per planning unit. It may have no rows or no
  columns.

- max_values:

  A single whole number, 0 or more, or `Inf`: rows with at most this
  many distinct values (zeros included) get them in the `values` column.
  The default, 5, covers small legends such as presence and absence; 0
  gives none (`NULL` for every row).

## Value

A data frame with one row per row of `rij`, in order, and the columns:

- `name`: the row name (character);

- `min`, `max` (double) and `n_values` (integer), over every column;

- `n_nonzero` (integer), `total`, `min_nonzero`, `max_nonzero` (double)
  and `n_values_nonzero` (integer), over the non-zero values;

- `values`: a list column holding, for each row with at most
  `max_values` distinct values, a double vector of them, zeros included,
  sorted increasing, and `NULL` for the other rows.

## Method

- **Which values count**: column `j` of a row holds the value stored
  there, or 0 where nothing is stored. Stored `NA` (and `NaN`) values
  are ignored, as `na.rm = TRUE` does: their columns hold no value at
  all, not 0. Stored zeros count as zeros, not as non-zero values.

- **Over every column** (`min`, `max`, `n_values`): the values of every
  column, zeros included, as `terra::as.data.frame(na.rm = TRUE)` gives
  them for the layer as a raster over the planning units (for example
  from
  [`rij_matrix_to_raster()`](https://ncc-cnc.github.io/constechr/reference/rij_matrix_to_raster.md)).
  A row has a zero if any column is not stored or stores 0. `n_values`
  is the number of distinct values, counting 0 once if any column holds
  it. A row with no non-zero values has `min` and `max` 0, and
  `n_values` 1, or 0 when no column holds a value (no columns, or every
  column a stored `NA`).

- **Over the non-zero values** (`n_nonzero`, `total`, `min_nonzero`,
  `max_nonzero`, `n_values_nonzero`): the stored values that are neither
  0 nor `NA`. With none, `n_nonzero`, `total` and `n_values_nonzero` are
  0, and `min_nonzero` and `max_nonzero` are `NA`.

- **Distinct values** are exact, as
  [`base::unique()`](https://rdrr.io/r/base/unique.html) finds them:
  values that differ in any bit are distinct (`-0` and `0` are the
  same). Values are not rounded or converted; convert them first with
  [`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md)
  to get the values of a GeoTIFF of a given data type.

- **Cost**: linear in the number of stored values. If every stored value
  is 1 (a presence-only matrix), the statistics come from a count of the
  stored values in each row. Otherwise the stored values are put in row
  order once (an integer index as long as the stored values, by radix
  sort of their row indices) and each row's values are summarised in
  turn. The matrix is never made dense, and only one row's values are
  copied at a time.

## See also

[`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md)
to convert values to a raster data type first.

Other rij:
[`clip_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/clip_rij_matrix.md),
[`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md),
[`read_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/read_rij_matrix.md),
[`rij_matrix_to_raster()`](https://ncc-cnc.github.io/constechr/reference/rij_matrix_to_raster.md)

## Examples

``` r
template <- system.file("extdata", "template.tif", package = "constechr")
rij <- read_rij_matrix(
  system.file("extdata", "rij.rds", package = "constechr"),
  template
)

# One row per layer, over all 96 planning units, zeros included
stats <- rij_layer_stats(rij)
stats[, c("name", "min", "max", "n_values", "n_nonzero", "total")]
#>    name min  max n_values n_nonzero total
#> 1  sp_a   0 1.00        2         5  5.00
#> 2  sp_b   0 1.00        2         3  3.00
#> 3 cover   0 7.25        5         4 11.45
stats$values
#> [[1]]
#> [1] 0 1
#> 
#> [[2]]
#> [1] 0 1
#> 
#> [[3]]
#> [1] 0.00 0.40 1.60 2.20 7.25
#> 

# Distinct values only for rows with at most 2 of them
rij_layer_stats(rij, max_values = 2)$values
#> [[1]]
#> [1] 0 1
#> 
#> [[2]]
#> [1] 0 1
#> 
#> [[3]]
#> NULL
#> 
```
