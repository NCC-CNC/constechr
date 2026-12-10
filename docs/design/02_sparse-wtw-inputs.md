# 02 Sparse WTW Inputs

A second output format for the WTW data prep: **sparse inputs** for scripted
WTW workflows (prioritizr, or wheretowork's `min_set_result()` run from a
script), for an AOI or national. This note holds the agreed spec; ADR 0031
records the decisions. The functions are built in the milestone "Sparse WTW
inputs (v0.5.0)" (issues #159 to #163), which ends with release v0.5.0.

## Why

At national scale (11,010,932 planning units, about 8,050 layers, 1.9
billion non-zero values) wtw-data-prep2's standard format cannot be built:
it writes one GeoTIFF per layer, then a dense `attribute.csv.gz`, and step
05's dense table alone would be about 0.7 to 1.7 TB. Prototype scripts
(`prep_inputs.R` nationally, `prep_inputs_aoi.R` for an AOI) built sparse
inputs straight from NAT_DATA in minutes (national: 4.2 minutes, 19.8 GB
peak memory).

wtw-data-prep2 will offer both formats, chosen in `setup.toml`. The rule is
that **everything except the storage format is identical to the standard
format**: the same layers, names, values, goals and metadata. So the
processing rules both formats share live in constechr, where they cannot
drift between the two. That includes step 04's WTW metadata rules
(`create_wtw_metadata()`), which the inventory had left in wtw-data-prep2;
they move to constechr as a use-case function (see
`01_wtw-data-prep2_inventory.md`).

## Pipeline by format

| wtw-data-prep2 step | Standard | Sparse |
| --- | --- | --- |
| 02 AOI to grid | Required: `aoi/pu_1km.tif` | Optional; without an AOI the planning units are every cell of `_1km/idx.tif` with data (national) |
| 03 national data | `extract_wtw_natdata()`: one GeoTIFF per layer in `tifs/` | `extract_wtw_natdata_sparse()`: one rij matrix per group in `rij/`, plus `rij/layers.csv` |
| 04 metadata | `wtw_layer_metadata()` on statistics read from the GeoTIFFs | `wtw_layer_metadata()` on statistics from `rij/layers.csv`; the same `wtw/metadata/wtw-metadata.csv` |
| 05 build | `attribute.csv.gz`, `spatial.tif`, boundary, configuration | `write_wtw_sparse_project()`: final matrices, `layers.csv`, boundary and planning units, in `wtw/` |

No AOI (a national run) is for the sparse format only.

## Values: identical to the standard format

### Data type conversion

Values are converted to the catalogue's `datatype` (from
`WTW_NAT_PREP_METADATA.csv`) exactly as writing the GeoTIFF and reading it
back would give:

- Integer types round halves away from zero (terra's rounding when writing
  with `round_int = TRUE`, ADR 0014), not base R `round()`, which rounds
  halves to even.
- `FLT4S` keeps single precision.
- Values a type cannot hold become NoData.

`NCC_SAR_AOH` is `INT2U`, so its 0.1-step values become whole numbers, and
values below 0.5 become 0. Function: `convert_to_datatype()` (issue #159),
whose Method section pins the details against a real terra write: a
`FLT4S` value beyond single precision becomes `Inf` or `-Inf`, not NoData
(GDAL 3.10 and later versions differ only within half a step of the
largest float);
with `round_int = FALSE` terra checks the range before cutting decimals
off; and on Windows `terra::round()` rounds 0.49999999999999994 up to 1,
which the function does not follow.

### Step 03 rules

- Features with no values in the planning units (before conversion) are
  dropped, as `extract_layers(drop_empty = TRUE)` does.
- Features left with no values by conversion are kept, empty: the standard
  format writes them as all-zero GeoTIFFs, so step 04 gives them metadata
  rows.

### Step 04 rules

Per layer: legend, values, colour, labels, name, units, provenance,
visible, hidden, downloadable and goal. They come from the catalogue,
`WTW_NAT_SPECIES_METADATA.xlsx`, and each layer's number of distinct values
and maximum over the planning units. Zeros count, as
`terra::as.data.frame(na.rm = TRUE)` of the GeoTIFF gives them. Functions:
`wtw_layer_metadata()` and `read_natdata_species_metadata()` (issue #161).

### Step 05 rules

In step 05's order:

1. Drop layers whose values sum to 0, with a warning.
2. Rename themes: `.` becomes `_` in the layer name.
3. Clamp weights at 0.
4. Classify includes and excludes: values at or below 0.5 become 0, above
   0.5 become 1.

Zeros are not stored.

### Layer names

A matrix's row names are the standard project's attribute column names:
the catalogue `prefix` plus the feature name (the `.rds` row name, or the
GeoTIFF's file name without extension), with step 05's theme rename. Names
are unique across groups because of the prefixes.

### Planning units

The same as the standard project's for the same AOI: the cells of
`pu_1km.tif` that are not `NA` and where the template has data, in terra's
cell order. Nationally, every template cell with data, including cells with
no data in any layer.

### Boundary

As wheretowork's `Dataset` builds it for the standard project:
`prioritizr::boundary_matrix()` on the planning-unit raster, converted from
CRS units to metres, or `geodesic_boundary_matrix()` for a lat/long raster
(ADR 0030); subset to the planning units.

## Sparse output files

Written to `<project_dir>/wtw/` by default.

| File | Contents |
| --- | --- |
| `planning_units.tif` | Planning-unit ids 1 to n (`INT4U`), `NA` elsewhere; the extent of the AOI raster, or of the national template |
| `pu_cells.rds` | Integer: the template (`_1km/idx.tif`) cell number of each planning unit; planning unit j is column j of every matrix |
| `species/<stem>.rds` | One `dgCMatrix` (layers by planning units) per NAT_DATA `.rds` file |
| `<type>_<folder>.rds` | GeoTIFF layers grouped by catalogue `type` and the last folder of `path`: `theme_habitat`, `include_includes`, `weight_carbon`, and so on |
| `boundary.rds` | `dsCMatrix`, n by n, in metres; the diagonal is each planning unit's perimeter |
| `layers.csv` | One row per layer; columns listed below. Its `file` column lists the matrices |
| `dropped_layers.csv` | `group`, `name`, `reason` for every feature dropped (no values in the planning units; no values after conversion; values sum to 0, ADR 0033) |

`layers.csv` columns, in order:

1. `group`, `file`, `row`, `name`.
2. From `wtw-metadata.csv`, lower-cased: `type`, `theme`, `goal`,
   `metadata_file` (its `File`). The display fields (`Name`, `Legend`,
   `Values`, `Color`, `Labels`, `Unit`, `Provenance`, `Visible`, `Hidden`,
   `Downloadable`) are not copied: join `metadata_file` to the metadata
   for them (ADR 0036).
3. Statistics after the step 05 rules: `n_pu`, `total`, `min_nonzero`,
   `max`, `n_values`.

`layers.csv` keeps the columns of the prototype outputs that existing
scripts read (`group`, `file`, `type`, `name`, `goal`); the prototype's
`groups.csv` and `format_version.txt` are not written (ADR 0035). A reader
loads the matrices listed in `unique(layers$file)`.

## Reading the sparse project

Two readers sit next to the writer, for wtw-solve and any other tool that
solves with the sparse project (issue #186, ADR 0037):

- `read_wtw_sparse_project(wtw_dir)` checks that `layers.csv`,
  `boundary.rds`, `planning_units.tif`, `pu_cells.rds` and every matrix in
  `unique(layers$file)` exist, and that `layers.csv` has `file`, `row`,
  `name`, `type`, `theme` and `goal`, with rows 1 to n per file, unique
  names and known types. It returns `layers.csv` typed as the writer
  returns it, and reads no matrix.
- `load_wtw_sparse_matrices(wtw_dir, layers, names = NULL)` reads each
  matrix file holding a layer in `names` (all for `NULL`), one at a time,
  checking it is a `dgCMatrix` with the row names of its `layers.csv`
  rows, in row order, and one column per planning unit; and that
  `boundary.rds` is n by n. It returns `list(theme, weight, include,
  exclude, boundary, pu_cells)`, a 0-row matrix for a type with none.

Goal ranges and planning-unit area stay with the solving tool.

## Intermediate files

Step 03 in the sparse format writes to `<project_dir>/rij/`:

- the group matrices of converted values (step 03 rules only);
- `planning_units.tif`, `pu_cells.rds` and `dropped_layers.csv`;
- `layers.csv` with `group`, `file`, `row`, `name`, `metadata_file` (the
  standard GeoTIFF's file name, `<name>.tif`), `subdir` (the catalogue
  `path`), `product_id`, `type`, `datatype` and the `rij_layer_stats()`
  columns (issue #160), with doubles and the `values` column written at
  full precision, so they read back identical (ADR 0032).

`extract_wtw_natdata_sparse()` writes them (issue #162).

Steps 04 and 05 read them, as the standard steps read `tifs/`.

## Memory

- Nationally, `.rds` files are not subset: they already have one column per
  national planning unit, so no copy is made.
- For an AOI, GeoTIFFs are cropped to the AOI's extent before conversion,
  which is much faster than converting nationally.
- Statistics are computed from the stored values, never from a dense copy.
- Peak memory is at most about twice the largest file (about 21 GB for
  `ncc_sdm`). Whole-matrix work that would make vectors as long as the
  stored values (3.5 GB of integers or logicals, 7 GB of doubles or
  pointers at 875 million values) is avoided where it is not needed:
  presence-only matrices skip conversion, rows with values are counted in
  chunks of the stored values, and step 05's value rules index the stored
  values by row only when a group mixes types.
- Measured on NAT_DATA_20261202 nationally (issue #172; R's `gc()` max
  used, 32 GB Windows workstation): step 03 peaks at 17.7 GB in 8 minutes
  and step 05 at 14.4 GB in 7 minutes (31.5 GB and 29.9 GB before). Each
  group alone peaks at most at 14.5 GB (`ncc_sdm`: its 10.1 GB matrix
  plus `rij_layer_stats()`); the rest of step 03's peak is likely garbage
  R has not yet collected. Non-presence groups still make whole-vector
  copies in conversion and statistics (about 4 to 5 times the matrix for
  `eccc_sar`), which is small next to `ncc_sdm`.

## Planned functions

| Function | Layer | Issue | What it does |
| --- | --- | --- | --- |
| `convert_to_datatype()` | Building block | #159 | Values as written to a terra data type and read back |
| `rij_layer_stats()` | Building block | #160 | Per-layer statistics from an rij matrix's stored values |
| `wtw_layer_metadata()`, `read_natdata_species_metadata()` | Use case (WTW, NAT_DATA) | #161 | Step 04's rules, from layer statistics, for either format |
| `extract_wtw_natdata_sparse()` | Use case (WTW) | #162 | Sparse step 03, for an AOI or national |
| `write_wtw_sparse_project()` | Use case (WTW) | #163 | Sparse step 05; then release v0.5.0 |
| `read_wtw_sparse_project()`, `load_wtw_sparse_matrices()` | Use case (WTW) | #186 | Read and check the sparse project, for wtw-solve |

## Not changed

- The standard format's outputs.
- The WTW app cannot read the sparse format yet; that is wheretowork's
  work, not constechr's.
