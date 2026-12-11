# Colours and labels of Where To Work layers with one or two values

The colours and labels wtw-data-prep2's step 04 gives layers with one or
two distinct values over the planning units, by NAT_DATA catalogue
`short_name`, in place of the catalogue's own. It is the default
`legends` of
[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md);
change rows or add some for other conventions.

## Usage

``` r
wtw_metadata_legends()
```

## Value

A data frame with one row per short name and the character columns
`short_name`, `color_1`, `label_1`, `color_2` and `label_2` (`NA` for
the catalogue's own).

## Method

Nothing is computed: the table is step 04's `case_when()` conditions on
`short_name` and the number of distinct values, written as data. A layer
with one distinct value (it covers every planning unit with the same
value) gets `color_1` and `label_1`; one with two (such as 0 and 1)
`color_2` and `label_2`. `NA` keeps the catalogue's `legend_color` or
`legend_label`, as do layers with more than two values and short names
not in the table. The table has `IUCN_BIRD`, as step 04 does, but
NAT_DATA's bird rows are `IUCN_BIRD_S1` to `IUCN_BIRD_S3`, so birds get
the catalogue's colours and labels; that is step 04's result, kept.

## See also

[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md),
which uses it.

Other wtw:
[`create_dataprep_template()`](https://ncc-cnc.github.io/constechr/reference/create_dataprep_template.md),
[`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md),
[`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md),
[`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md),
[`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md),
[`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md),
[`load_wtw_sparse_matrices()`](https://ncc-cnc.github.io/constechr/reference/load_wtw_sparse_matrices.md),
[`read_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/read_wtw_sparse_project.md),
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md),
[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md),
[`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)

## Examples

``` r
wtw_metadata_legends()
#>     short_name color_1    label_1            color_2 label_2
#> 1      ECCC_CH #756bb1    Habitat #00000000, #756bb1    <NA>
#> 2     ECCC_SAR #fb9a99      Range #00000000, #fb9a99    <NA>
#> 3    IUCN_AMPH #a6cee3    Habitat               <NA>    <NA>
#> 4    IUCN_BIRD #ff7f00    Habitat               <NA>    <NA>
#> 5    IUCN_MAMM #b15928    Habitat               <NA>    <NA>
#> 6    IUCN_REPT #b2df8a    Habitat               <NA>    <NA>
#> 7      NSC_END #4575b4 Occurrence               <NA>    <NA>
#> 8      NSC_SAR #d73027 Occurrence               <NA>    <NA>
#> 9      NSC_SPP #e6f598 Occurrence               <NA>    <NA>
#> 10     NCC_SDM #ecde10    Habitat               <NA>    <NA>
#> 11 NCC_SAR_AOH #da10ec    Habitat #00000000, #da10ec    <NA>
#> 12         KBA #1c9099        KBA               <NA>    <NA>
#> 13       CPCAD #7fbc41   included               <NA>    <NA>

# Another colour for single-value KBA layers
legends <- wtw_metadata_legends()
legends$color_1[legends$short_name == "KBA"] <- "#000000"
```
