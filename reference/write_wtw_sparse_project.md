# Write a sparse Where To Work project from sparse layers and metadata

Writes the final sparse inputs of a Where To Work (WTW) project, for
scripted WTW workflows (prioritizr, or wheretowork's `min_set_result()`
run from a script), from the sparse layers
[`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md)
writes and the project's WTW metadata. It is the sparse format's step 05
of wtw-data-prep2 (ADR 0031): it applies step 05's rules to the layers,
takes names, goals and the other fields from the metadata, and writes
the matrices, layer and group tables, planning units and boundary
matrix. The layers, names, values, goals and metadata are those of the
standard WTW project for the same planning units; only the storage
differs.

## Usage

``` r
write_wtw_sparse_project(
  project_dir,
  metadata = file.path(project_dir, "wtw", "metadata", "wtw-metadata.csv"),
  rij_dir = "rij",
  output_dir = "wtw",
  goal_decimals = 7,
  overwrite = TRUE
)
```

## Arguments

- project_dir:

  The WTW project folder: a single folder path, holding `rij_dir`, under
  which `output_dir` is written. Missing output folders are created.
  Where the project lives is each tool's own setting.

- metadata:

  The project's WTW metadata, one row per layer, either:

  - a path to a CSV file, by default the project's
    `wtw/metadata/wtw-metadata.csv`, as wtw-data-prep2's step 04 writes
    it (the rows of
    [`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md))
    and a user may have edited it; or

  - a data frame, such as
    [`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md)
    returns.

  It needs the columns `Type`, `Theme`, `File`, `Name`, `Legend`,
  `Values`, `Color`, `Labels`, `Unit`, `Provenance`, `Visible`,
  `Hidden`, `Downloadable` and `Goal`; others are ignored. `File` names
  a layer's GeoTIFF in the standard format, the `metadata_file` of
  `rij_dir`'s `layers.csv`. `Type` must be one of `"theme"`, `"weight"`,
  `"include"` or `"exclude"`, and `Goal` a number or empty.

- rij_dir:

  The folder
  [`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md)
  wrote, as a path relative to `project_dir`. The default, `"rij"`, is
  its default.

- output_dir:

  The folder the sparse inputs are written to, as a path relative to
  `project_dir`, other than `rij_dir`. The default, `"wtw"`, is the
  project's WTW folder, where the standard format writes its files.

- goal_decimals:

  The decimal places each layer's goal is rounded to
  ([`round()`](https://rdrr.io/r/base/Round.html)): a single whole
  number of 0 or more, or `NULL` or `Inf` to keep the metadata's full
  precision. The default, 7, gives the goals the standard project's
  `-configs.yaml` holds, as
  [`yaml::write_yaml()`](https://yaml.r-lib.org/reference/write_yaml.html)
  writes them, which are the goals the WTW app solves with (ADR 0034).

- overwrite:

  A single logical: `TRUE` (the default) replaces existing files;
  `FALSE` stops with an error, before anything is written, if a file to
  write exists.

## Value

The layer table, invisibly: a data frame with one row per layer of the
matrices written, by group and row, and the columns `group`, `file` (the
matrix file, relative to `output_dir`), `row` (the layer's row in it),
`name` (its row name); the metadata's fields, lower-cased: `type`,
`theme`, `title` (`Name`), `legend`, `values`, `color`, `labels`,
`unit`, `provenance`, `visible`, `hidden`, `downloadable` (text, `NA`
where missing), `goal` (a number rounded to `goal_decimals` decimal
places, `NA` where missing) and `metadata_file` (`File`); then
statistics of the final values over the planning units, from
[`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md):
`n_pu` (planning units with a non-zero value), `total`, `min_nonzero`,
`max` and `n_values` (distinct values, zeros included).

## Method

1.  **Inputs**: `rij_dir`'s `layers.csv` (its `group`, `file`, `row`,
    `name`, `metadata_file`, `subdir` and `datatype` columns),
    `dropped_layers.csv`, `planning_units.tif`, `pu_cells.rds` and group
    matrices, as
    [`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md)
    writes them. A metadata file is read as wtw-data-prep2's step 05
    reads it with
    [`readr::read_csv()`](https://readr.tidyverse.org/reference/read_delim.html):
    every column as text, empty fields and `NA` as missing, and spaces
    around unquoted fields trimmed. Its encoding is guessed: UTF-8 (with
    or without a byte order mark) if its bytes are valid UTF-8,
    otherwise Windows-1252. A data frame's columns are turned into text
    with [`as.character()`](https://rdrr.io/r/base/character.html), and
    empty strings are missing.

2.  **Checks**, step 05's checks 1 to 3, before anything is read or
    written; each error names the rows: metadata rows whose `File` is
    not a layer of `layers.csv` (1); layers with no metadata row (2); a
    `Type` other than `"theme"`, `"weight"`, `"include"` or `"exclude"`
    (3). Also an error: two metadata rows with the same `File`, a `Goal`
    that is not a number, and two layers with the same name after the
    theme rename; and a `goal_decimals` that is not a whole number of 0
    or more, `NULL` or `Inf`. Step 05's check 4, manual legends against
    each layer's values, is left to the caller, which has `layers.csv`'s
    `values` and `n_values` columns for it.

3.  **Step 05's rules**, in step 05's order, for each layer:

    1.  a layer whose values sum to 0 (stored `NA` values ignored) is
        dropped, with a warning naming its `File`; step 05 tests the
        sum, not whether any value is non-zero. A layer holding both
        `Inf` and `-Inf` is kept, as step 05's
        `terra::global(na.rm = TRUE)` sum is not 0 for it;

    2.  themes: `.` becomes `_` in the layer's name;

    3.  weights: values below 0 become 0 (`terra::clamp(lower = 0)`);

    4.  includes and excludes: values at or below 0.5 become 0 and
        values above 0.5 become 1, as
        [`terra::classify()`](https://rspatial.github.io/terra/reference/classify.html)
        with the intervals `(-Inf, 0.5]` and `(0.5, Inf]` gives them
        (closed on the right; `-Inf` and `NA` are left as they are).

    Rules 2 to 4 follow the metadata's `Type`, not the catalogue's.
    Stored zeros are then dropped
    ([`Matrix::drop0()`](https://rdrr.io/pkg/Matrix/man/drop0.html)). A
    layer emptied by rules 3 and 4 is kept, as the standard project
    keeps it.

4.  **Groups**: each group matrix of `rij_dir` is read whole, one at a
    time, and written to the same relative path in `output_dir` with its
    layers in metadata order and the dropped layers removed. A group
    with no layer left is not written. Groups are in `layers.csv`'s
    order.

5.  **Planning units**: `planning_units.tif` and `pu_cells.rds` are
    copied from `rij_dir`; planning unit `j` is column `j` of every
    matrix.

6.  **Boundary**, as wheretowork's `Dataset` builds it for the standard
    project: for a lat/long `planning_units.tif`,
    [`geodesic_boundary_matrix()`](https://ncc-cnc.github.io/constechr/reference/geodesic_boundary_matrix.md),
    in metres; otherwise
    [`prioritizr::boundary_matrix()`](https://prioritizr.net/reference/boundary_matrix.html)
    on it (raster cells, edges and perimeters from the cell size, in CRS
    units), multiplied by the CRS's linear unit in metres
    ([`terra::linearUnits()`](https://rspatial.github.io/terra/reference/linearUnits.html),
    GDAL's factor; 1 when the raster has no CRS). Then its rows and
    columns are subset to the planning units, in planning-unit order.
    Nationally that is about 22 million neighbour pairs.

7.  **Goals**: each layer's `Goal` is rounded to `goal_decimals` decimal
    places with [`round()`](https://rdrr.io/r/base/Round.html), in
    `layers.csv` and the returned table. With the default, 7, they equal
    the goals of the standard project's `-configs.yaml`, which
    [`yaml::write_yaml()`](https://yaml.r-lib.org/reference/write_yaml.html)
    writes with 7 decimal places, for goals from 1e-4 to 1. They differ
    only for a goal exactly halfway at the 8th decimal place, and for
    goals below 1e-4, which yaml writes in scientific notation. With
    `NULL` or `Inf` the goals keep the metadata's full precision. The
    metadata is not changed.

8.  **Statistics** in `layers.csv` come from
    [`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md)
    on the final matrices.

The other fields of each layer come from the metadata, so edits to
`wtw-metadata.csv` (goals, names, legends) carry through, as they do in
the standard format. Memory: one group matrix at a time, about two to
three times its size while the rules are applied; the matrices are never
made dense. Decisions are recorded in ADR 0031, ADR 0033 and ADR 0034.

## Files written

In `<project_dir>/<output_dir>/`:

- the group matrices, `species/<stem>.rds` and `<type>_<folder>.rds`:
  `Matrix::dgCMatrix`, layers by planning units, with the layers' names
  as row names, no column names and no stored zeros;

- `groups.csv`: one row per matrix, with `group`, `file` (relative to
  `output_dir`), `type` (its layers' types, separated by `;` if more
  than one), `source` (its layers' NAT_DATA folders, the `subdir` of
  `layers.csv`, separated by `;`), `n_layers`, `nnz` (stored values) and
  `presence_only` (`TRUE` if it stores values and all are 1);

- `layers.csv`: one row per layer, as returned (see Value);

- `dropped_layers.csv`: `group`, `name` and `reason`: the rows of
  `rij_dir`'s, then the layers dropped by rule 1, with the reason
  `"no values after conversion to <datatype>"` (a layer with no non-zero
  value) or `"values sum to 0"`;

- `planning_units.tif` and `pu_cells.rds`, copied from `rij_dir`;

- `boundary.rds`: a `Matrix::dsCMatrix`, planning units by planning
  units, in metres; off the diagonal the length of the edge two planning
  units share, on it each planning unit's perimeter;

- `format_version.txt`: `1`, the sparse layout's version.

The CSV files are written with
[`utils::write.csv()`](https://rdrr.io/r/utils/write.table.html)
(`row.names = FALSE`), missing values as empty fields and doubles with
the fewest significant digits (15 to 17) that read back identical, as
[`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md)
writes them. Other files in `output_dir`, such as the standard format's,
are left as they are, including group matrices of an earlier run that
this one does not write; `groups.csv` lists the matrices.

## See also

[`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md),
which writes `rij_dir`;
[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md)
for the metadata;
[`geodesic_boundary_matrix()`](https://ncc-cnc.github.io/constechr/reference/geodesic_boundary_matrix.md)
and
[`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md),
which it calls.

Other wtw:
[`create_dataprep_template()`](https://ncc-cnc.github.io/constechr/reference/create_dataprep_template.md),
[`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md),
[`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md),
[`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md),
[`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md),
[`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md),
[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md),
[`wtw_metadata_legends()`](https://ncc-cnc.github.io/constechr/reference/wtw_metadata_legends.md),
[`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)

## Examples

``` r
# A small NAT_DATA-like folder (see extract_wtw_natdata_sparse()): the
# species and the weight layers, for an AOI
natdata_dir <- system.file("extdata", "natdata", package = "constechr")
catalogue <- read_natdata_metadata(natdata_dir, active_only = FALSE)
layers <- read_natdata_metadata(natdata_dir)
keep <- layers$type == "weight" | layers$file_name == "features.rds"
layers <- layers[keep, ]
project_dir <- file.path(tempdir(), "wtw_sparse_project")
aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")

if (requireNamespace("prioritizr", quietly = TRUE) &&
  requireNamespace("readxl", quietly = TRUE)) {
  # Steps 02 and 03: planning units and sparse layers
  pu <- create_wtw_planning_units(aoi, natdata_dir, project_dir)
  rij <- extract_wtw_natdata_sparse(
    natdata_dir, project_dir,
    layers = layers, progress = NULL
  )

  # Step 04: the metadata, from the layers' statistics
  metadata <- wtw_layer_metadata(
    data.frame(
      file = rij$metadata_file, subdir = rij$subdir,
      n_values = rij$n_values, max = rij$max, product_id = rij$product_id
    ),
    catalogue, read_natdata_species_metadata(natdata_dir)
  )
  metadata_file <- file.path(project_dir, "wtw-metadata.csv")
  utils::write.csv(metadata, metadata_file, row.names = FALSE)

  # Step 05: the sparse project
  x <- write_wtw_sparse_project(project_dir, metadata_file)
  x[, c("group", "name", "type", "title", "goal", "n_pu", "max")]
  list.files(file.path(project_dir, "wtw"), recursive = TRUE)
  read.csv(file.path(project_dir, "wtw", "groups.csv"))

  # Planning units by planning units, in metres
  bm <- readRDS(file.path(project_dir, "wtw", "boundary.rds"))
  bm[1:3, 1:3]
}
#> Dropped 1 row of
#> /__w/_temp/Library/constechr/extdata/natdata/themes/species/features.rds with
#> no values in the planning units: "sp_b".
#> 3 x 3 sparse Matrix of class "dsCMatrix"
#>                    
#> [1,] 4000 1000    .
#> [2,] 1000 4000 1000
#> [3,]    . 1000 4000
```
