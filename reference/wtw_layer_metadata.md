# Where To Work layer metadata from layer statistics

Builds the rows of a Where To Work (WTW) project's `wtw-metadata.csv`,
one per layer: its type, theme, name, legend, values, colours, labels,
unit, provenance, visibility and goal. They come from the NAT_DATA
catalogue, the species spreadsheet and each layer's number of distinct
values and maximum over the planning units. These are the rules of
wtw-data-prep2's step 04 (`create_wtw_metadata()`). They work on
statistics, not on files, so the standard format (statistics read from
its GeoTIFFs) and the sparse format (statistics from its rij matrices,
[`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md))
write the same file for the same layers (ADR 0031).

## Usage

``` r
wtw_layer_metadata(
  layers,
  catalogue,
  species,
  legends = wtw_metadata_legends(),
  goals = c(habitat = "0.2")
)
```

## Arguments

- layers:

  The layers: a data frame with one row per layer and the columns:

  - `file`: the layer's GeoTIFF file name in the standard format, such
    as `"T_NAT_ECCC_CH_END_COSEWIC_277.tif"` (non-empty strings);

  - `subdir`: its folder, the catalogue's `path`, such as
    `"themes/species/eccc_ch"` (strings; `NA` is read as `""`);

  - `n_values`: the number of distinct values over the planning units,
    zeros included (whole numbers, 0 or more, not `NA`);

  - `max`: the largest value over the planning units (numbers);

  - `product_id` (optional): the catalogue row's `product_id`, which
    picks it directly; where it is missing or `NA`, the row is matched
    from `file` and `subdir` (see "Method").

  `n_values` and `max` are the statistics
  [`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md)
  returns, and those of `terra::as.data.frame(na.rm = TRUE)` of the
  layer's GeoTIFF. Other columns are ignored.

- catalogue:

  The NAT_DATA catalogue, every row:
  `read_natdata_metadata(natdata_dir, active_only = FALSE)`. It needs
  the columns `type`, `category`, `legend_name`, `theme_group_name`,
  `short_name`, `path`, `wtw_file_name`, `legend_color`, `legend_label`,
  `unit`, `provenance`, `visible`, `hidden` and `downloadable`, and
  `product_id` when `layers` has it.

- species:

  The species spreadsheet: a named list of data frames, one per sheet,
  as
  [`read_natdata_species_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_species_metadata.md)
  returns. A species layer's sheet needs the columns `File`,
  `Common_Name` and `Goal`. Only used for species layers, so
  [`list()`](https://rdrr.io/r/base/list.html) will do when there are
  none.

- legends:

  The colours and labels of layers with one or two distinct values, by
  catalogue `short_name`: a data frame with the columns `short_name`,
  `color_1`, `label_1`, `color_2` and `label_2` (strings, `NA` for the
  catalogue's own). The default,
  [`wtw_metadata_legends()`](https://ncc-cnc.github.io/constechr/reference/wtw_metadata_legends.md),
  is wtw-data-prep2's table.

- goals:

  The goals of layers other than species, by catalogue `category`: a
  named character vector. The default, `c(habitat = "0.2")`, is
  wtw-data-prep2's: a goal of 0.2 for habitat layers and none (`""`) for
  the rest. Species goals always come from the species spreadsheet.

## Value

A data frame with one row per layer, in the order of `layers`, and the
character columns `Type`, `Theme`, `File`, `Name`, `Legend`, `Values`,
`Color`, `Labels`, `Unit`, `Provenance`, `Visible`, `Hidden`,
`Downloadable` and `Goal`. Row names are `1` to the number of rows.
Nothing is written.

## Method

**Catalogue row.** Each layer gets one row of `catalogue`:

1.  with a `product_id`, the row with that `product_id`;

2.  otherwise, if rows whose `category` is `"species"` have the layer's
    `subdir` as their `path`, a species layer: the one such row, or,
    when several share the folder (NAT_DATA's IUCN birds, one row per
    season), the one whose `short_name` is the folder name upper-cased,
    `"_S"` and the season, the first number between underscores in
    `file` (so `T_NAT_IUCN_BIRD_Acanthis_flammea_2_aoh.tif` in
    `themes/species/iucn_bird` gets `IUCN_BIRD_S2`);

3.  otherwise, the row whose `wtw_file_name` is `file`.

A layer with no catalogue row, or more than one, is an error naming it.

**Species row.** A layer whose catalogue row has `category` `"species"`
takes its name and goal from the species spreadsheet: the sheet named
after the last folder of the row's `path`, upper-cased (`eccc_ch` gives
`ECCC_CH`), and its row whose `File` is `file`. A missing sheet, or no
row or several, is an error naming the layer.

**Columns**, as character, with `n` the layer's `n_values` and `max` its
maximum:

- `Type`, `Theme`, `Unit`, `Provenance`, `Visible`, `Hidden` and
  `Downloadable`: the catalogue's `type`, `theme_group_name`, `unit`,
  `provenance`, `visible`, `hidden` and `downloadable`.

- `File`: `file`.

- `Name`: the species row's `Common_Name` for species, otherwise the
  catalogue's `legend_name`.

- `Legend`: `"continuous"` if `n` is more than 2, otherwise `"manual"`.

- `Values`: `"0, 1"` if `n` is 2 and `max` is 1; `"0,<max>"` (no space)
  if `n` is 2 otherwise; `max` if `n` is 1; otherwise `""`.

- `Color` and `Labels`: for `n` of 1 or 2, `legends`' `color_<n>` and
  `label_<n>` for the catalogue's `short_name`; otherwise, or where that
  is `NA` or the `short_name` is not in `legends`, the catalogue's
  `legend_color` and `legend_label`.

- `Goal`: for species, the species row's `Goal`; otherwise `goals` for
  the catalogue's `category`, or `""` for a category not in it.

Values are turned into text with
[`as.character()`](https://rdrr.io/r/base/character.html): numbers with
up to 15 significant digits (`0.25`, `1e+05`), logicals as `"TRUE"` and
`"FALSE"`, and `NA` stays `NA` (written as `NA` by
[`utils::write.csv()`](https://rdrr.io/r/utils/write.table.html)).
Nothing is rounded or trimmed.

Written with `utils::write.csv(x, path, row.names = FALSE)`, the result
is the file wtw-data-prep2's step 04 writes for the same layers in the
same order, byte for byte. Intended changes from it: layers come from a
table rather than the files in `tifs/`, a `product_id` can pick the
catalogue row, species folders are not named one by one, and a layer
with no catalogue or species row is an error naming it.

## See also

[`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md)
and
[`read_natdata_species_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_species_metadata.md)
for `catalogue` and `species`;
[`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md)
for the statistics.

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
[`wtw_metadata_legends()`](https://ncc-cnc.github.io/constechr/reference/wtw_metadata_legends.md),
[`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)

## Examples

``` r
# A small NAT_DATA-like folder: a catalogue and a species spreadsheet
natdata_dir <- system.file("extdata", "natdata", package = "constechr")
catalogue <- read_natdata_metadata(natdata_dir, active_only = FALSE)

# Statistics of five layers, as step 03 would write them: three species
# (features.rds) and the cover layer as a theme and a weight
layers <- data.frame(
  file = c(
    "T_sp_a.tif", "T_sp_b.tif", "T_cover.tif", "T_cover.tif",
    "W_cover.tif"
  ),
  subdir = c(rep("themes/species", 3), rep("themes/habitat", 2)),
  n_values = c(2, 1, 5, 5, 5),
  max = c(1, 1, 7.25, 7.25, 7.25)
)

if (requireNamespace("readxl", quietly = TRUE)) {
  species <- read_natdata_species_metadata(natdata_dir)
  metadata <- wtw_layer_metadata(layers, catalogue, species)
  metadata[c("File", "Name", "Legend", "Values", "Color", "Goal")]

  # Written as wtw-data-prep2's step 04 writes wtw-metadata.csv
  path <- file.path(tempdir(), "wtw-metadata.csv")
  utils::write.csv(metadata, path, row.names = FALSE)
}

# Layers other than species need no spreadsheet; a product_id picks the
# catalogue row directly
wtw_layer_metadata(
  data.frame(
    file = "W_cover.tif", subdir = "themes/habitat", n_values = 1,
    max = 3, product_id = 3
  ),
  catalogue,
  species = list()
)
#>     Type Theme        File          Name Legend Values Color Labels Unit
#> 1 weight       W_cover.tif Fixture cover manual      3 Blues          ha
#>   Provenance Visible Hidden Downloadable Goal
#> 1   national   FALSE  FALSE         TRUE  0.2
```
