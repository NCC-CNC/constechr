# Convert values to a raster data type

Returns values exactly as they would be after writing them to a GeoTIFF
of one of terra's data types and reading them back, without writing a
file. Use it where values must match a raster written with
[`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md)
or
[`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)
but are kept in memory, such as an rij matrix that stands in for a set
of GeoTIFFs: values with decimals become whole numbers in an integer
type, and values a type cannot hold become `NA`.

## Usage

``` r
convert_to_datatype(x, datatype, round_int = TRUE)
```

## Arguments

- x:

  The values: a numeric vector, a base matrix or array, or a sparse
  matrix (`Matrix::dgCMatrix`), such as an rij matrix.

- datatype:

  The data type to convert to, one of terra's types: `"INT1U"`,
  `"INT2U"`, `"INT2S"`, `"INT4U"`, `"INT4S"`, `"INT8U"`, `"INT8S"`,
  `"FLT4S"` or `"FLT8S"`.

- round_int:

  A single logical, as in
  [`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md).
  `TRUE` (the default) rounds values to the nearest whole number, halves
  away from zero, before converting them to an integer type
  (`"INT..."`); `FALSE` cuts the decimals off (towards zero), as terra
  does when it writes them. Float types (`"FLT4S"`, `"FLT8S"`) are never
  rounded, whatever `round_int` is.

## Value

`x` with its values converted: a numeric vector, matrix or array of the
same shape, with the same names and other attributes as `x`; or, for a
`dgCMatrix`, a `dgCMatrix` of the same dimensions and names, with no
stored zeros. A vector, matrix or array holds integers for `"INT1U"`,
`"INT2U"`, `"INT2S"` and `"INT4S"` and doubles for the other types, as
terra reads them back from a file (ADR 0019); a `dgCMatrix` always
stores doubles.

## Method

Each value is converted on its own, as
[`terra::writeRaster()`](https://rspatial.github.io/terra/reference/writeRaster.html)
(terra 1.9) converts it when writing a GeoTIFF of `datatype` that is
then read back:

- **Integer types**: with `round_int = TRUE`, the value is first rounded
  to the nearest whole number, halves away from zero (0.5 to 1, 1.5 to
  2, 2.5 to 3, -0.5 to -1, 0.49999999999999994 to 0), as
  [`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md)
  rounds with
  [`terra::round()`](https://rspatial.github.io/terra/reference/math-generics.html).
  Base R's [`round()`](https://rdrr.io/r/base/Round.html) is not used:
  it rounds halves to even, so 0.5 would become 0 and 2.5 would
  become 2. The value is then cut off to a whole number, towards zero,
  which changes it only with `round_int = FALSE` (0.7 becomes 0, -1.5
  becomes -1).

- **Values an integer type cannot hold** become `NA`, as terra writes
  them as NoData. A type holds the whole numbers from its smallest to
  its largest value, less its NoData value (the largest value of an
  unsigned type, the smallest of a signed one): `"INT1U"` 0 to 254,
  `"INT2U"` 0 to 65,534, `"INT2S"` -32,767 to 32,767, `"INT4U"` 0 to
  4,294,967,294, `"INT4S"` -2,147,483,647 to 2,147,483,647, `"INT8U"` 0
  to 2^64 - 4,096 and `"INT8S"` -(2^63 - 1,024) to 2^63 - 1,024 (for the
  64-bit types, the largest numbers R's doubles hold short of the NoData
  value). terra checks a value against the type's range before cutting
  it off, so with `round_int = FALSE` a value below 0 becomes `NA` in an
  unsigned type (-0.4 in `"INT1U"`), and a value above the largest
  becomes `NA` in a signed type (32,767.4 in `"INT2S"`), although
  cutting it off would give a number the type holds.

- **`"FLT4S"`**: the nearest single-precision value (as
  [`writeBin()`](https://rdrr.io/r/base/readBin.html) with `size = 4`
  and [`readBin()`](https://rdrr.io/r/base/readBin.html) give it), so
  about 7 significant digits are kept: 0.1 becomes 0.10000000149011612.
  Rounding is to the nearest (IEEE 754), so a value up to half a step
  beyond the largest single-precision value (3.4028234663852886e38)
  becomes that value, and one further beyond becomes `Inf` or `-Inf`; a
  value too small in size becomes 0. Older GDAL versions (such as GDAL
  3.10) write every value beyond the largest as an infinity, so values
  in that half step differ.

- **`"FLT8S"`**: values are unchanged.

- **Missing values**: `NA` and `NaN` become `NA`, in every type. `Inf`
  and `-Inf` become `NA` in integer types and stay as they are in float
  types.

- **Sparse matrices**: only the stored values of a `dgCMatrix` are
  converted. Values that become 0 are then dropped
  ([`Matrix::drop0()`](https://rdrr.io/pkg/Matrix/man/drop0.html)), so
  the result is still sparse and stores no zeros; stored `NA` values are
  kept. Its dimensions and row and column names are kept.

The tests check the result against a real write and read with terra on
Linux and Windows. terra's own result differs by platform in two cases,
which this function does not follow: on Windows,
[`terra::round()`](https://rspatial.github.io/terra/reference/math-generics.html)
rounds 0.49999999999999994 (the largest double below 0.5) and its
negative to 1 and -1, where this function gives 0; and terra's
conversion of exactly 2^64 to `"INT8U"` and 2^63 to `"INT8S"` is
undefined in C++ (on Windows 2^64 is written as 0), where this function
gives `NA`.

The data type rules follow ADR 0014 and ADR 0027; ADR 0031 records why
the sparse WTW inputs convert values this way.

## See also

[`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md)
and
[`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md),
which write values in these data types;
[`read_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/read_rij_matrix.md)
for rij matrices.

Other raster:
[`align_raster()`](https://ncc-cnc.github.io/constechr/reference/align_raster.md),
[`geodesic_boundary_matrix()`](https://ncc-cnc.github.io/constechr/reference/geodesic_boundary_matrix.md),
[`polygonize_raster()`](https://ncc-cnc.github.io/constechr/reference/polygonize_raster.md),
[`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md),
[`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)

## Examples

``` r
# Integer types round halves away from zero; values a type cannot hold
# become NA (INT1U holds 0 to 254)
convert_to_datatype(c(0.4, 0.5, 2.5, 254.6, -1, NA), "INT1U")
#> [1]  0  1  3 NA NA NA

# With round_int = FALSE the decimals are cut off, as terra writes them
convert_to_datatype(c(0.4, 0.5, 2.5, -1.5), "INT2S", round_int = FALSE)
#> [1]  0  0  2 -1

# FLT4S keeps single precision
print(convert_to_datatype(0.1, "FLT4S"), digits = 17)
#> [1] 0.10000000149011612

# An rij matrix: values that become 0 are dropped
rij <- Matrix::sparseMatrix(
  i = c(1, 1, 2), j = c(1, 3, 2), x = c(0.3, 1.6, 2.5),
  dims = c(2, 3), dimnames = list(c("sp_a", "sp_b"), NULL)
)
convert_to_datatype(rij, "INT2U")
#> 2 x 3 sparse Matrix of class "dgCMatrix"
#>           
#> sp_a . . 2
#> sp_b . 3 .
```
