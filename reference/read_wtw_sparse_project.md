# Read and check the layer table of a sparse Where To Work project

Reads `layers.csv` of a sparse Where To Work (WTW) project, as
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
writes it, and checks that the project is complete and its table
consistent, before a scripted solve loads the matrices with
[`load_wtw_sparse_matrices()`](https://ncc-cnc.github.io/constechr/reference/load_wtw_sparse_matrices.md).
It reads no matrix.

## Usage

``` r
read_wtw_sparse_project(wtw_dir)
```

## Arguments

- wtw_dir:

  The sparse project folder: a single folder path, the
  `<project_dir>/<output_dir>` of
  [`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md),
  by default `<project_dir>/wtw`. Where the project lives is each tool's
  own setting.

## Value

`layers.csv` as a data frame, typed as the table
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
returns (see its Value), with row names 1 to n.

## Method

1.  **Files**: `wtw_dir` must hold `layers.csv`, `boundary.rds`,
    `planning_units.tif` and `pu_cells.rds`.

2.  **Reading**: `layers.csv` is read with
    [`utils::read.csv()`](https://rdrr.io/r/utils/read.table.html),
    every column as text and empty fields as missing, then typed as
    [`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
    returns its table: `row`, `n_pu` and `n_values` as integers; `goal`,
    `total`, `min_nonzero` and `max` as doubles, read back exactly as
    written (ADR 0032); the other columns as text. Columns other than
    these are kept as text.

3.  **Checks**, each error naming the rows or values at fault:
    `layers.csv` has the columns `file`, `row`, `name`, `type`, `theme`
    and `goal`; every file in `unique(file)` exists in `wtw_dir`; each
    file's `row` values are 1 to n, once each; names are given and
    unique; `type` is `"theme"`, `"weight"`, `"include"` or `"exclude"`;
    and `row`, `goal` and the statistics columns hold numbers (`row`
    whole numbers).

Goals are not range-checked, and planning-unit area is not computed:
both are the solving tool's (ADR 0037). Matrix contents are checked by
[`load_wtw_sparse_matrices()`](https://ncc-cnc.github.io/constechr/reference/load_wtw_sparse_matrices.md)
as it reads them.

## See also

[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md),
which writes the project;
[`load_wtw_sparse_matrices()`](https://ncc-cnc.github.io/constechr/reference/load_wtw_sparse_matrices.md)
to load its matrices.

Other wtw:
[`create_dataprep_template()`](https://ncc-cnc.github.io/constechr/reference/create_dataprep_template.md),
[`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md),
[`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md),
[`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md),
[`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md),
[`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md),
[`load_wtw_sparse_matrices()`](https://ncc-cnc.github.io/constechr/reference/load_wtw_sparse_matrices.md),
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md),
[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md),
[`wtw_metadata_legends()`](https://ncc-cnc.github.io/constechr/reference/wtw_metadata_legends.md),
[`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)

## Examples

``` r
# A sparse project of the species and weight layers of a small
# NAT_DATA-like folder, for an AOI (see write_wtw_sparse_project())
natdata_dir <- system.file("extdata", "natdata", package = "constechr")
aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")
project_dir <- file.path(tempdir(), "wtw_sparse_read")

if (requireNamespace("prioritizr", quietly = TRUE) &&
  requireNamespace("readxl", quietly = TRUE)) {
  layers <- read_natdata_metadata(natdata_dir)
  keep <- layers$type == "weight" | layers$file_name == "features.rds"
  create_wtw_planning_units(aoi, natdata_dir, project_dir)
  rij <- extract_wtw_natdata_sparse(
    natdata_dir, project_dir,
    layers = layers[keep, ], progress = NULL
  )
  metadata <- wtw_layer_metadata(
    data.frame(
      file = rij$metadata_file, subdir = rij$subdir,
      n_values = rij$n_values, max = rij$max, product_id = rij$product_id
    ),
    read_natdata_metadata(natdata_dir, active_only = FALSE),
    read_natdata_species_metadata(natdata_dir)
  )
  write_wtw_sparse_project(project_dir, metadata)

  x <- read_wtw_sparse_project(file.path(project_dir, "wtw"))
  x[, c("file", "row", "name", "type", "goal")]
}
#> Dropped 1 row of
#> /__w/_temp/Library/constechr/extdata/natdata/themes/species/features.rds with
#> no values in the planning units: "sp_b".
#>                   file row    name   type      goal
#> 1 species/features.rds   1  T_sp_a  theme 0.2500000
#> 2 species/features.rds   2 T_cover  theme 0.3333333
#> 3   weight_habitat.rds   1 W_cover weight 0.2000000
```
