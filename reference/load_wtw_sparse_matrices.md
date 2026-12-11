# Load the matrices of a sparse Where To Work project

Loads the layers, boundary and planning units of a sparse Where To Work
(WTW) project, as
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
writes it, for a scripted solve: one matrix of layers by planning units
for each type, as prioritizr and wheretowork's `min_set_result()` take
them.

## Usage

``` r
load_wtw_sparse_matrices(
  wtw_dir,
  layers = read_wtw_sparse_project(wtw_dir),
  names = NULL
)
```

## Arguments

- wtw_dir:

  The sparse project folder: a single folder path, as for
  [`read_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/read_wtw_sparse_project.md).

- layers:

  The project's layer table. The default,
  `read_wtw_sparse_project(wtw_dir)`, reads it; give it to load from a
  table already read. It needs the columns `file`, `row`, `name` and
  `type`, and is checked as
  [`read_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/read_wtw_sparse_project.md)
  checks it.

- names:

  The layers to load: `NULL` (the default) for all, or a character
  vector of names from `layers$name`, in any order.

## Value

A list:

- `theme`, `weight`, `include` and `exclude`: `Matrix::dgCMatrix`,
  layers by planning units, with the layers' names as row names (`NULL`
  for 0 rows) and no column names; column `j` is planning unit `j`;

- `boundary`: `boundary.rds`, planning units by planning units, in
  metres; off the diagonal the length of the edge two planning units
  share, on it each planning unit's perimeter;

- `pu_cells`: `pu_cells.rds`, the template cell number of each planning
  unit.

## Method

1.  **Planning units**: `pu_cells.rds` is read; `n`, its length, is the
    number of planning units. It must be a vector of numbers with no
    missing value.

2.  **Boundary**: `boundary.rds` is read and must be `n` by `n`. It is
    returned as written: a `Matrix::dsCMatrix` in metres.

3.  **Matrices**: each file in `unique(layers$file)` that holds a layer
    in `names` is read whole, one at a time, then freed; a file with no
    layer in `names` is not read (nor checked). Each file read must be a
    `Matrix::dgCMatrix` with `n` columns and the row names of its
    `layers` rows in `row` order, no more and no fewer. Its rows in
    `names` are kept, by `type`.

4.  **Binding**: each type's kept rows are bound
    ([`rbind()`](https://rdrr.io/r/base/cbind.html)) in the order of
    `layers`' files (first appearance), then `row`. A type with no layer
    kept is a 0-row `dgCMatrix` with `n` columns.

Values are returned as written: no rule is applied, and goals, which are
in `layers`, are not range-checked (ADR 0037). Memory: the kept rows,
plus the largest file read, plus the boundary; nationally the species
file `ncc_sdm` alone is about 10 GB.

## See also

[`read_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/read_wtw_sparse_project.md)
for the layer table;
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md),
which writes the project.

Other wtw:
[`create_dataprep_template()`](https://ncc-cnc.github.io/constechr/reference/create_dataprep_template.md),
[`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md),
[`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md),
[`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md),
[`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md),
[`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md),
[`read_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/read_wtw_sparse_project.md),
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
project_dir <- file.path(tempdir(), "wtw_sparse_load")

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

  wtw_dir <- file.path(project_dir, "wtw")
  x <- load_wtw_sparse_matrices(wtw_dir)
  lapply(x[c("theme", "weight", "include", "exclude")], dim)

  # Only some layers, from a table already read
  table <- read_wtw_sparse_project(wtw_dir)
  x <- load_wtw_sparse_matrices(wtw_dir, table, names = table$name[1])
  rownames(x$theme)
}
#> Dropped 1 row of
#> /__w/_temp/Library/constechr/extdata/natdata/themes/species/features.rds with
#> no values in the planning units: "sp_b".
#> [1] "T_sp_a"
```
