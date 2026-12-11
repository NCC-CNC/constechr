# Extract NAT_DATA layers into sparse Where To Work inputs

Extracts the layers of a NAT_DATA folder (ConsTech's shared national
data) for a Where To Work (WTW) project's planning units as sparse
matrices (rij matrices), for an area of interest (AOI) or nationally,
and writes them with a layer table to the project's `rij` folder. It is
the sparse format's step 03 of wtw-data-prep2 (ADR 0031), the
counterpart of
[`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md),
which writes one GeoTIFF per layer: the layers, names and values are the
same, only the storage differs.

## Usage

``` r
extract_wtw_natdata_sparse(
  natdata_dir,
  project_dir,
  aoi_raster = file.path(project_dir, "aoi", "pu_1km.tif"),
  layers = read_natdata_metadata(natdata_dir),
  rij_dir = "rij",
  round_int = TRUE,
  max_values = 5,
  overwrite = TRUE,
  progress = function(i, n, layer) {
    
    cli::cli_inform("Layer {i} of {n}: {basename(layer)}")
 },
  template_file = "_1km/idx.tif"
)
```

## Arguments

- natdata_dir:

  The NAT_DATA folder: a single path to an existing folder, such as a
  dated release (`NAT_DATA_20261009`). Its template, the file
  `template_file`, is opened with
  [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
  and, by default, its catalogue read with
  [`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md).
  Where NAT_DATA lives is each tool's own setting; this function only
  reads from it.

- project_dir:

  The WTW project folder: a single folder path, under which `rij_dir` is
  written. Missing folders, `project_dir` included, are created. Where
  the project lives is each tool's own setting.

- aoi_raster:

  The planning units, either:

  - a raster on the template's grid, as a path to a raster file or a
    `SpatRaster` with one layer: every cell that is not `NA` and where
    the template has data is a planning unit, whatever its value, the
    same planning units as
    [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
    extracts for. The default is the project's `aoi/pu_1km.tif`, as
    [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
    writes it; or

  - `NULL` for national inputs: every template cell with data is a
    planning unit.

- layers:

  The layers to extract: a data frame with one row per layer and a
  `file` column of full file paths (GeoTIFFs on the template's grid, or
  `.rds` rij matrices built on the template), as
  [`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md)
  returns. These columns are used when present:

  - `prefix`: put before each feature's name (`NA` or absent for none);

  - `datatype`: the data type the values are converted to, one of
    terra's types. Needed for every `.rds` layer; a GeoTIFF layer
    without one takes its file's stored type, as
    [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
    does;

  - `type`: the layer's role in a WTW project (`theme`, `weight`,
    `include`, ...), needed for every GeoTIFF layer, as it names the
    layer's group;

  - `subdir`: the layer's NAT_DATA folder (the catalogue's `path`),
    which names a GeoTIFF layer's group and is written to `layers.csv`;

  - `product_id`: written to `layers.csv`.

  Other columns are ignored. The default is the active layers of
  `natdata_dir`'s catalogue; pass some of its rows to extract only those
  layers.

- rij_dir:

  The folder the files are written to, as a path relative to
  `project_dir`. The default, `"rij"`, is the folder wtw-data-prep2's
  sparse steps 04 and 05 read.

- round_int:

  A single logical, as in
  [`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md):
  `TRUE` (the default) rounds values halves away from zero before an
  integer data type, as
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  writes them; `FALSE` cuts the decimals off.

- max_values:

  A single whole number, 0 or more, or `Inf`, passed to
  [`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md):
  layers with at most this many distinct values, zeros included, have
  them in `layers.csv`'s `values` column. The default, 5, is the number
  wtw-data-prep2's step 05 expects.

- overwrite:

  A single logical: `TRUE` (the default) replaces existing files;
  `FALSE` stops with an error, before any layer is read, if a file to
  write exists.

- progress:

  `NULL` for no progress messages, or a function called before each
  layer (row of `layers`) is extracted as `progress(i, n, layer)`, with
  the layer's number `i`, the number of layers `n` and the layer's path
  `layer`. The default prints a short message naming the layer, since a
  national extraction can take a while.

- template_file:

  The template's file within `natdata_dir`, as a path relative to it,
  passed to
  [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
  as its `file`. The default, `"_1km/idx.tif"`, is NAT_DATA's national
  template. Another path opens a template kept elsewhere in the folder,
  such as another version or resolution of the grid.

## Value

The layer table, invisibly: a data frame with one row per feature of the
matrices written, by group in the order written, and the columns
`group`, `file` (the matrix file, relative to `rij_dir`), `row` (the
feature's row in it), `name`, `metadata_file` (`<name>.tif`, the
standard format's file name), `subdir`, `product_id`, `type` and
`datatype` (from `layers`), then the columns of
[`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md)
other than `name` (`min`, `max`, `n_values`, `n_nonzero`, `total`,
`min_nonzero`, `max_nonzero`, `n_values_nonzero` and the list column
`values`) over the planning units.

## Method

1.  **Template**:
    [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
    opens `template_file` in `natdata_dir`, by default `_1km/idx.tif`,
    the national grid of 1 km cells in Canada_Albers_WGS_1984; only
    which of its cells have data is used.

2.  **Planning units**: with `aoi_raster`, its cells that are not `NA`
    where the template has data, matched by position on the shared grid
    as in
    [`clip_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/clip_rij_matrix.md),
    in terra's cell order; with `aoi_raster = NULL`, every template cell
    with data, in cell order. Planning unit `j` is column `j` of every
    matrix. Raster, not vector, operations: nothing is resampled and no
    areas are computed.

3.  **Each layer**, one at a time, in the order of `layers`:

    - An `.rds` rij matrix (one column per template cell with data) is
      read whole. Nationally it is used as it is, with no copy; for an
      AOI its planning-unit columns are kept.

    - A GeoTIFF is read as an rij matrix with
      [`prioritizr::rij_matrix()`](https://prioritizr.net/reference/rij_matrix.html),
      as
      [`read_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/read_rij_matrix.md)
      does: nationally on the template; for an AOI, the layer and the
      template are first cropped to `aoi_raster`'s extent and the layer
      is read on the cropped template, whose cells with data in the AOI
      are the planning units in the same order. Cropping does not change
      any cell's value, so the values are those of a national read, in
      much less time. `NA` becomes 0.

    - Features (rows) with no values in the planning units (every value
      0 or `NA`) are dropped before conversion, named in a message, and
      listed in `dropped_layers.csv`, as
      [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
      drops them; a layer left with none is skipped.

    - The values are converted to the layer's `datatype` with
      [`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md)
      (with `round_int`), so they are what writing the standard format's
      GeoTIFF and reading it back gives. A matrix whose stored values
      are all 1 is left as it is, since every type holds 1. Features
      left with no values by conversion are kept, as the standard format
      writes them as GeoTIFFs of zeros. A value the data type cannot
      hold is an error naming the layer: the standard format would write
      NoData there and lose planning units in step 05.

    - **Names**: each feature is named `prefix` followed by the `.rds`
      row name, or the GeoTIFF's file name without its extension (its
      layer names, for a file with several layers), the standard
      format's GeoTIFF file name without `.tif`.

    - Memory is freed ([`gc()`](https://rdrr.io/r/base/gc.html)) after
      each layer. Statistics are computed from the stored values
      ([`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md));
      nothing is made dense.

4.  **Groups**: each `.rds` layer is a group named after its file name
    without its extension, written to `<rij_dir>/species/<group>.rds`.
    GeoTIFF layers are grouped by `type` and the last folder of
    `subdir`, as `<type>_<folder>` (`theme_habitat`, `include_includes`,
    `weight_carbon`, ...; `<type>` alone when `subdir` is empty), one
    matrix per group with its layers' features in the order of `layers`,
    written to `<rij_dir>/<group>.rds` after the group's last layer is
    extracted. A group with no features left is not written. Names must
    be unique across all groups.

Arguments, `aoi_raster`, the template, the layers (files exist, GeoTIFFs
on the template's grid, data types, types, group files and GeoTIFF
feature names unique) and the output files are checked before any layer
is read. A name repeated by an `.rds` layer is found when it is read;
the error names the layer, and the files written before it are kept.

## Files written

In `<project_dir>/<rij_dir>/`:

- `planning_units.tif`: the planning-unit ids, 1 to the number of
  planning units, as `INT4U`, `NA` elsewhere, in one band named `pu`, on
  `aoi_raster`'s grid and extent, or the template's for national inputs;

- `pu_cells.rds`: an integer vector, the template cell number of each
  planning unit;

- the group matrices: `Matrix::dgCMatrix`, features by planning units,
  with the features' names as row names and no column names;

- `layers.csv`: one row per feature of the matrices, as returned (see
  Value), written with
  [`utils::write.csv()`](https://rdrr.io/r/utils/write.table.html)
  (`row.names = FALSE`) with `NA` as an empty field. Doubles are written
  with the fewest significant digits (15 to 17) that read back identical
  with [`utils::read.csv()`](https://rdrr.io/r/utils/read.table.html),
  so a `FLT4S` value such as 0.10000000149011612 survives. The `values`
  column holds the distinct values in the same form, separated by commas
  without spaces, and is empty where there are more than `max_values`;

- `dropped_layers.csv`: the `group`, `name` and `reason` of each feature
  dropped, the reason being `"no values in the planning units"`, written
  in the same way (only the header when none is dropped).

wtw-data-prep2's sparse steps 04 and 05 read `layers.csv` (its
`metadata_file`, `subdir`, `product_id`, `n_values`, `max` and `values`
columns) and the matrices. Decisions are recorded in ADR 0031 and ADR
0032.

## See also

[`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
for the standard format;
[`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md),
which writes `aoi/pu_1km.tif`;
[`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md)
and
[`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md),
which it calls.

Other wtw:
[`create_dataprep_template()`](https://ncc-cnc.github.io/constechr/reference/create_dataprep_template.md),
[`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md),
[`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md),
[`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md),
[`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md),
[`load_wtw_sparse_matrices()`](https://ncc-cnc.github.io/constechr/reference/load_wtw_sparse_matrices.md),
[`read_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/read_wtw_sparse_project.md),
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md),
[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md),
[`wtw_metadata_legends()`](https://ncc-cnc.github.io/constechr/reference/wtw_metadata_legends.md),
[`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)

## Examples

``` r
# A small NAT_DATA-like folder: a 10 x 10 template and a catalogue of
# three active layers. features.rds has a feature "cover" and the theme
# layer cover.tif has the same prefix, T_, so both would be named T_cover:
# extract the species and the weight layers
natdata_dir <- system.file("extdata", "natdata", package = "constechr")
layers <- read_natdata_metadata(natdata_dir)
keep <- layers$type == "weight" | layers$file_name == "features.rds"
layers <- layers[keep, ]
project_dir <- file.path(tempdir(), "wtw_sparse")

# National inputs: every template cell with data is a planning unit
if (requireNamespace("prioritizr", quietly = TRUE)) {
  x <- extract_wtw_natdata_sparse(
    natdata_dir, project_dir,
    aoi_raster = NULL, layers = layers, progress = NULL
  )
  x[, c("group", "name", "datatype", "n_nonzero", "max", "n_values")]
  list.files(file.path(project_dir, "rij"), recursive = TRUE)

  # The species matrix: 3 features by 96 planning units, cover's values
  # rounded for INT1U
  rij <- readRDS(file.path(project_dir, "rij", "species", "features.rds"))
  dim(rij)
  rij["T_cover", rij["T_cover", ] > 0]

  # For an AOI: write its planning units (step 02), then extract; sp_b has
  # no values in it, so it is dropped
  aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")
  pu <- create_wtw_planning_units(aoi, natdata_dir, project_dir)
  x <- extract_wtw_natdata_sparse(
    natdata_dir, project_dir,
    layers = layers, progress = NULL
  )
  x[, c("group", "name", "n_nonzero", "max")]
  read.csv(file.path(project_dir, "rij", "dropped_layers.csv"))
}
#> Dropped 1 row of
#> /__w/_temp/Library/constechr/extdata/natdata/themes/species/features.rds with
#> no values in the planning units: "sp_b".
#>      group   name                          reason
#> 1 features T_sp_b no values in the planning units
```
