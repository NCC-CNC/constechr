# Read the NAT_DATA species spreadsheet

Reads the species spreadsheet of a NAT_DATA folder (ConsTech's shared
national data), `WTW_NAT_SPECIES_METADATA.xlsx`, which has one sheet per
species source (such as `ECCC_CH` or `IUCN_BIRD`) and one row per
species layer, with its file name, common name and goal. Pass the list
it returns as the `species` of
[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md).
It needs the readxl package.

## Usage

``` r
read_natdata_species_metadata(
  natdata_dir,
  file = "WTW_NAT_SPECIES_METADATA.xlsx"
)
```

## Arguments

- natdata_dir:

  The NAT_DATA folder: a single path to an existing folder, such as a
  dated release (`NAT_DATA_20261009`). Where NAT_DATA lives is each
  tool's own setting; this function only reads from it.

- file:

  The spreadsheet's file within `natdata_dir`, as a path relative to it.
  The default, `"WTW_NAT_SPECIES_METADATA.xlsx"`, is NAT_DATA's
  spreadsheet, read by wtw-data-prep2's step 04.

## Value

A named list of tibbles (data frames), one per sheet, named after the
sheets, in the workbook's order. Nothing is written.

## Method

Every sheet is read, in the workbook's order, with
`readxl::read_excel(path, sheet = name)` and its defaults, as
wtw-data-prep2's step 04 reads them: the first row as column names, kept
as they are, and each column's type guessed from its cells (numbers as
double, text as character, a column of empty cells as logical `NA`).
Nothing is changed after reading.

## See also

[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md),
which uses it;
[`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md)
for the layer catalogue.

Other natdata:
[`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md),
[`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md),
[`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md)

## Examples

``` r
# A small NAT_DATA-like folder, with a spreadsheet of one sheet for its
# one species source (themes/species/features.rds)
natdata_dir <- system.file("extdata", "natdata", package = "constechr")
if (requireNamespace("readxl", quietly = TRUE)) {
  species <- read_natdata_species_metadata(natdata_dir)
  names(species)
  species$SPECIES[c("File", "Common_Name", "Goal")]
}
#> # A tibble: 3 × 3
#>   File        Common_Name   Goal
#>   <chr>       <chr>        <dbl>
#> 1 T_sp_a.tif  Alpha        0.25 
#> 2 T_sp_b.tif  Beta's       1    
#> 3 T_cover.tif Cover, plant 0.333
```
