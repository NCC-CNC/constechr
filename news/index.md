# Changelog

## constechr 0.7.0

A minor release that adds readers of the sparse WTW project, for
wtw-solve and other tools that solve with it
([\#186](https://github.com/NCC-CNC/constechr/issues/186)). Tools
install it with `pak::pak("NCC-CNC/constechr@v0.7.0")`. No existing
function changes.

### New features

- [`read_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/read_wtw_sparse_project.md)
  reads and checks the layer table of a sparse WTW project, and
  [`load_wtw_sparse_matrices()`](https://ncc-cnc.github.io/constechr/reference/load_wtw_sparse_matrices.md)
  loads its matrices by type (`theme`, `weight`, `include`, `exclude`),
  with the boundary and planning units, checking each file against
  `layers.csv` as it reads it. They are for wtw-solve and other tools
  that solve with the sparse project
  ([\#186](https://github.com/NCC-CNC/constechr/issues/186), ADR 0037).

## constechr 0.6.0

A minor release that trims the sparse WTW project to what a scripted
solve uses ([\#180](https://github.com/NCC-CNC/constechr/issues/180),
[\#182](https://github.com/NCC-CNC/constechr/issues/182)). Tools install
it with `pak::pak("NCC-CNC/constechr@v0.6.0")`. No arguments change; two
output files and ten `layers.csv` columns of
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
are removed, which 0.x allows in a minor release (ADR 0004). The
matrices, their values and goals, `dropped_layers.csv`, the planning
units and `boundary.rds` are unchanged.

### Breaking changes

- [`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
  no longer writes `groups.csv` or `format_version.txt`
  ([\#180](https://github.com/NCC-CNC/constechr/issues/180), ADR 0035).
  `layers.csv` lists the matrices in its `file` column, so a reader
  loads `unique(layers$file)` in place of `groups.csv`’s `file`.
- [`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)’s
  `layers.csv` and returned table keep only the columns a scripted solve
  uses: `group`, `file`, `row`, `name`, `type`, `theme`, `goal`,
  `metadata_file` and the statistics
  ([\#182](https://github.com/NCC-CNC/constechr/issues/182), ADR 0036).
  The display fields `title`, `legend`, `values`, `color`, `labels`,
  `unit`, `provenance`, `visible`, `hidden` and `downloadable` are no
  longer copied; join `metadata_file` to `wtw-metadata.csv`’s `File` for
  them.

## constechr 0.5.1

A patch release that makes raster writes round exactly on every platform
([\#165](https://github.com/NCC-CNC/constechr/issues/165)). Tools
install it with `pak::pak("NCC-CNC/constechr@v0.5.1")`. No arguments
change; results change only on Windows, for two values.

### Bug fixes

- [`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md),
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md),
  [`align_raster()`](https://ncc-cnc.github.io/constechr/reference/align_raster.md)
  and
  [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  now round values for an integer data type with the same exact rule as
  [`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md),
  run in terra, instead of
  [`terra::round()`](https://rspatial.github.io/terra/reference/math-generics.html).
  On Windows,
  [`terra::round()`](https://rspatial.github.io/terra/reference/math-generics.html)
  rounded 0.49999999999999994 (the largest double below 0.5) and its
  negative to 1 and -1; they are now written as 0 on every platform. No
  other value changes
  ([\#165](https://github.com/NCC-CNC/constechr/issues/165)).

## constechr 0.5.0

Adds the sparse format of the Where To Work (WTW) data prep, for an AOI
or national, with the processing rules it shares with the standard
format (milestone “Sparse WTW inputs (v0.5.0)”, issues
[\#158](https://github.com/NCC-CNC/constechr/issues/158) to
[\#163](https://github.com/NCC-CNC/constechr/issues/163), ADR 0031).
Tools install it with `pak::pak("NCC-CNC/constechr@v0.5.0")`. A minor
release, since it adds functions (ADR 0004); no existing function’s
results or arguments change. The new functions are
[`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md),
[`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md),
[`read_natdata_species_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_species_metadata.md),
[`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md),
[`wtw_metadata_legends()`](https://ncc-cnc.github.io/constechr/reference/wtw_metadata_legends.md),
[`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md)
and
[`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md).

### New functions

- [`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md)
  returns values exactly as writing them to a GeoTIFF of one of terra’s
  data types and reading them back would give, without writing a file
  ([\#159](https://github.com/NCC-CNC/constechr/issues/159)). It takes a
  numeric vector, a matrix or a `dgCMatrix` (whose zeros after
  conversion are dropped). Integer types round halves away from zero
  with `round_int = TRUE`, as
  [`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md)
  does; values a type cannot hold become `NA`; `FLT4S` keeps single
  precision. The sparse WTW inputs use it so their values match the
  standard format’s (ADR 0031).
- [`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md)
  computes per-layer statistics of an rij matrix from its stored values,
  without a dense copy
  ([\#160](https://github.com/NCC-CNC/constechr/issues/160)). Over every
  column, zeros included: `min`, `max` and `n_values` (the number of
  distinct values), as `terra::as.data.frame(na.rm = TRUE)` of the layer
  as a raster gives them. Over the non-zero values: `n_nonzero`,
  `total`, `min_nonzero`, `max_nonzero` and `n_values_nonzero`. A list
  column holds the sorted distinct values of rows with at most
  `max_values` of them. Stored `NA` values are ignored. It is linear in
  the number of stored values, with a fast path for presence-only
  matrices. The sparse WTW inputs use it for step 04’s statistics (ADR
  0031).
- [`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md)
  builds the rows of a Where To Work project’s `wtw-metadata.csv` from
  per-layer statistics (distinct values and maximum), the NAT_DATA
  catalogue and the species spreadsheet
  ([\#161](https://github.com/NCC-CNC/constechr/issues/161)). These are
  wtw-data-prep2’s step 04 rules (`create_wtw_metadata()`), moved here
  so its standard and sparse formats write the same file; written with
  `write.csv(row.names = FALSE)` the result is byte-identical to step
  04’s. A `product_id` column can pick each layer’s catalogue row;
  without it, species layers are matched by folder (birds by season) and
  others by `wtw_file_name`. A layer with no catalogue or species row is
  an error naming it. Step 04’s colour and label table is the default of
  its `legends` argument,
  [`wtw_metadata_legends()`](https://ncc-cnc.github.io/constechr/reference/wtw_metadata_legends.md),
  and the habitat goal of 0.2 the default of `goals`.
- [`read_natdata_species_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_species_metadata.md)
  reads NAT_DATA’s `WTW_NAT_SPECIES_METADATA.xlsx`, one data frame per
  sheet, as step 04 read it
  ([\#161](https://github.com/NCC-CNC/constechr/issues/161)). It needs
  readxl, now in `Suggests`.
- [`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md)
  is the sparse format’s step 03
  ([\#162](https://github.com/NCC-CNC/constechr/issues/162)): for an
  AOI’s planning units, or nationally with `aoi_raster = NULL`, it
  writes one rij matrix per group (`species/<stem>.rds` per NAT_DATA
  `.rds` file, `<type>_<folder>.rds` for GeoTIFF layers) to the
  project’s `rij` folder, with `planning_units.tif`, `pu_cells.rds`,
  `layers.csv` (the layers’ catalogue fields and
  [`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md)
  statistics, doubles at full precision) and `dropped_layers.csv`.
  Features are named, dropped and converted to their data type as
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  writes them, so each value equals the standard format’s GeoTIFF; a
  value the data type cannot hold is an error. National `.rds` files are
  used without copies, and for an AOI GeoTIFFs are read on the AOI’s
  extent (ADR 0031, ADR 0032).
- [`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
  is the sparse format’s step 05
  ([\#163](https://github.com/NCC-CNC/constechr/issues/163)): from the
  `rij` folder and the project’s WTW metadata (`wtw-metadata.csv`, as a
  user may have edited it, or a data frame), it checks them as step 05
  does (checks 1 to 3), applies step 05’s rules (drop layers whose
  values sum to 0, with a warning; theme rename; weight clamp; include
  and exclude classification at 0.5) and writes the final matrices,
  `groups.csv`, `layers.csv` (the metadata fields, goals included, and
  statistics of the final values), `dropped_layers.csv`, the planning
  units, `boundary.rds` (in metres, as wheretowork builds it for the
  standard project) and `format_version.txt` to the project’s `wtw`
  folder. The layers, names, values and goals equal those of the
  standard project’s `attribute.csv.gz` (ADR 0031, ADR 0033).
- [`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
  rounds each layer’s goal to `goal_decimals` decimal places, 7 by
  default, so its goals equal those the standard project’s
  `-configs.yaml` holds (written by
  [`yaml::write_yaml()`](https://yaml.r-lib.org/reference/write_yaml.html))
  and the WTW app solves with; `NULL` or `Inf` keeps the metadata’s full
  precision ([\#171](https://github.com/NCC-CNC/constechr/issues/171),
  ADR 0034). yaml is now in `Suggests`, for a test.

### Other changes

- [`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md)
  and
  [`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
  use less memory nationally, with the same outputs
  ([\#172](https://github.com/NCC-CNC/constechr/issues/172)). On
  NAT_DATA_20261202 (no AOI), R’s peak fell from 31.5 GB to 17.7 GB in
  step 03 and from 29.9 GB to 14.4 GB in step 05. Rows with values are
  now counted in chunks of the stored values, and step 05 applies its
  weight and include or exclude rules without a vector of each stored
  value’s type: both made vectors as long as the stored values (3.5 to 7
  GB each for `ncc_sdm`’s 875 million values).

### Example data

- `inst/extdata/natdata` has a species spreadsheet,
  `WTW_NAT_SPECIES_METADATA.xlsx`, for its `features.rds`, and its
  catalogue’s two habitat rows now have a `wtw_file_name`, as NAT_DATA’s
  do ([\#161](https://github.com/NCC-CNC/constechr/issues/161)).

## constechr 0.4.1

A patch release that fixes folder creation on Windows
([\#154](https://github.com/NCC-CNC/constechr/issues/154)). Tools
install it with `pak::pak("NCC-CNC/constechr@v0.4.1")`. No function’s
results or arguments change.

### Bug fixes

- [`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md),
  and the functions that create the folders they write to, now accept a
  Windows path with doubled backslashes, such as a `project_dir` read
  from wtw-data-prep2’s `setup.toml`
  ([\#154](https://github.com/NCC-CNC/constechr/issues/154)). Recursive
  [`dir.create()`](https://rdrr.io/r/base/files2.html) failed on these
  paths, so the folders could not be created. Repeated separators are
  now collapsed before a folder is created, on Windows only.
- When
  [`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md)
  cannot create a folder, its error now gives the system’s reason as
  well as the folder.

## constechr 0.4.0

Adds
[`geodesic_boundary_matrix()`](https://ncc-cnc.github.io/constechr/reference/geodesic_boundary_matrix.md)
([\#149](https://github.com/NCC-CNC/constechr/issues/149)). Tools
install it with `pak::pak("NCC-CNC/constechr@v0.4.0")`. A minor release,
since it adds a function (ADR 0004); no existing function’s results or
arguments change. v0.3.1 was never released.

### New functions

- [`geodesic_boundary_matrix()`](https://ncc-cnc.github.io/constechr/reference/geodesic_boundary_matrix.md)
  builds the boundary matrix of a lat/long raster with edge lengths in
  geodesic metres on the WGS84 ellipsoid, where
  [`prioritizr::boundary_matrix()`](https://prioritizr.net/reference/boundary_matrix.html)
  gives degrees
  ([\#149](https://github.com/NCC-CNC/constechr/issues/149), ADR 0030).
  Ported from wtw-data-prep2, which uses it for WTW boundary data; it
  gives the same result as the original.

## constechr 0.3.0

Third release
([\#142](https://github.com/NCC-CNC/constechr/issues/142)).
[`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
treats a WTW project’s AOI as a boundary, as every other AOI function
does. Tools install it with `pak::pak("NCC-CNC/constechr@v0.3.0")`. A
minor release, since it changes a documented result (ADR 0004).

### Breaking changes

- [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  writes `aoi_file` (`aoi/aoi.shp`) as the AOI dissolved into one area
  in the template’s CRS, the `aoi` it returns, without the input’s
  attributes ([\#142](https://github.com/NCC-CNC/constechr/issues/142)).
  A shapefile keeps one placeholder field, `FID`, as GDAL writes it.
  Before, `aoi.shp` was the input feature with its attributes. Nothing
  in wtw-data-prep2 reads those attributes. `pu_1km.shp`, `pu_1km.tif`
  and the returned list are unchanged for any AOI that worked before.

### Other changes

- [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  accepts an AOI of several features and dissolves it into one area
  through
  [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md),
  with a message naming how many features were dissolved, instead of
  stopping with “`aoi` must be one feature”
  ([\#142](https://github.com/NCC-CNC/constechr/issues/142)). ADR 0026
  (decision 2) and ADR 0018 are amended.

## constechr 0.2.0

Second release
([\#105](https://github.com/NCC-CNC/constechr/issues/105)). It refactors
and extends v0.1.0’s functions: a public vector reader, an AOI that is
always one area, clearer names, and simpler writing and template
arguments. Tools install it with `pak::pak("NCC-CNC/constechr@v0.2.0")`.
The entries for the development versions below give the detail, and the
ADRs in `docs/decisions/` the reasons.

### Breaking changes

Removed or renamed outright, without a deprecation period, by the
owner’s decision while constechr is 0.x (ADR 0026). Passing a removed
argument is R’s “unused argument” error.

- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  no longer has `union`: an AOI is always dissolved into one area, with
  no attributes
  ([\#102](https://github.com/NCC-CNC/constechr/issues/102)). To read
  features with their attributes, use
  [`read_layer()`](https://ncc-cnc.github.io/constechr/reference/read_layer.md).
- [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  no longer has `aoi_union`, and its AOI must be one feature; dissolve
  several first, for example with
  [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  ([\#102](https://github.com/NCC-CNC/constechr/issues/102)). With a
  one-feature AOI and the defaults, its outputs are unchanged.
- [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  and
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md):
  the output folder argument `dir` is now `output_dir`
  ([\#109](https://github.com/NCC-CNC/constechr/issues/109)).

### New functions

- [`read_layer()`](https://ncc-cnc.github.io/constechr/reference/read_layer.md)
  reads one layer of a vector file or folder as `sf`, as stored
  ([\#104](https://github.com/NCC-CNC/constechr/issues/104)).
  [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  reads files through it.
- [`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md)
  writes a raster to one file at a given path, one layer or several as
  bands ([\#108](https://github.com/NCC-CNC/constechr/issues/108), ADR
  0027).

### New arguments and defaults

- [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)’s
  `cells` defaults to `"centre"` instead of being required
  ([\#106](https://github.com/NCC-CNC/constechr/issues/106), ADR 0008).
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  and
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  keep `"touches"`.
- `polygonize_raster(dissolve = TRUE)` merges cells into one feature per
  value, with values kept exact
  ([\#107](https://github.com/NCC-CNC/constechr/issues/107)).
- [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md),
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  and
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  gain `template_file`, the national template’s path within
  `natdata_dir`, defaulting to `"_1km/idx.tif"` as before
  ([\#110](https://github.com/NCC-CNC/constechr/issues/110)).

### Other changes

- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  stops with a clear error naming invalid geometries, instead of failing
  inside GEOS or passing a single invalid feature on; it does not repair
  them ([\#103](https://github.com/NCC-CNC/constechr/issues/103)). It
  accepts geometry collections that hold only polygons
  ([\#103](https://github.com/NCC-CNC/constechr/issues/103)), and a
  multi-layer source given without a layer reads its first layer, with a
  message ([\#104](https://github.com/NCC-CNC/constechr/issues/104)).
- With `datatype = NULL`, a raster with no stored data type, such as one
  held in memory, is written in a type inferred from its values, with a
  message, instead of being an error
  ([\#108](https://github.com/NCC-CNC/constechr/issues/108), ADR 0027).
  Where a type was found before, it is still used.
- [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  keeps layers with the same file name apart in memory (`rij`, `rij.1`)
  ([\#96](https://github.com/NCC-CNC/constechr/issues/96), ADR 0015).
- Argument checks shared between files are in one place
  ([\#53](https://github.com/NCC-CNC/constechr/issues/53)); no change to
  results or messages.

## constechr 0.1.0.9009

- [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md),
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  and
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  gain `template_file`, the national template’s file within
  `natdata_dir` as a path relative to it, passed to
  [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
  as its `file`
  ([\#110](https://github.com/NCC-CNC/constechr/issues/110)). The
  default, `"_1km/idx.tif"`, is the file they opened before, so no
  existing call or result changes. Another path opens a template kept
  elsewhere in a NAT_DATA folder, such as another version or resolution.
  It is the last argument of each, so positional calls keep working.
  When the template cannot be opened, the error names `template_file`
  and the path tried.

## constechr 0.1.0.9008

- New
  [`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md)
  writes a raster to one file at a given path
  ([\#108](https://github.com/NCC-CNC/constechr/issues/108), ADR 0027):
  one layer, or several layers as the bands of one file, each band named
  after its layer. It is the writer
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)
  already used internally, now exported with its checks: missing parent
  folders are created, and `filename` must be a single path, not inside
  an existing file, not a file `x` is read from, and not an existing
  file with `overwrite = FALSE`. Rounding (`round_int`) and NoData are
  as in
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md).
- With `datatype = NULL`, a raster with no stored data type (held in
  memory, such as one made or changed in R) or with layers of different
  stored types is no longer an error: its data type is inferred from its
  values, and a message names the type and why
  ([\#108](https://github.com/NCC-CNC/constechr/issues/108), ADR 0027).
  Whole numbers get the smallest integer type that holds their range
  without its NoData value (`INT1U`, `INT2U` or `INT4U` when the
  smallest value is 0 or more, else `INT2S` or `INT4S`); values with
  decimals, or beyond 32-bit integers, get `FLT4S` (`FLT8S` beyond its
  range); all `NA` gets `INT1U`. This applies to
  [`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md),
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)
  (for each file),
  [`align_raster()`](https://ncc-cnc.github.io/constechr/reference/align_raster.md)
  (for an in-memory input written to `filename`) and
  [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  and
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  (for a layer with no `datatype` in `layers`, no `datatype` argument
  and no stored type, such as an `.rds` rij matrix, which no longer
  stops the call before extracting). Where a data type was found before,
  it is still used, so no call that worked before changes its output.

## constechr 0.1.0.9007

### Breaking changes

Renamed outright, without a deprecation period, by the owner’s decision
while constechr is 0.x
([\#109](https://github.com/NCC-CNC/constechr/issues/109), ADR 0026).
Passing `dir` is now R’s “unused argument” error.

- [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  and
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md):
  the output folder argument `dir` is now `output_dir`, matching
  constechr’s other folder arguments (`natdata_dir`, `project_dir`,
  `tifs_dir`) and no longer shadowing
  [`base::dir()`](https://rdrr.io/r/base/list.files.html). Behaviour is
  unchanged; only the name changes. Calls that pass the folder by
  position are unaffected; calls that name it (`dir = "out"`) must use
  `output_dir = "out"`. Error messages name `output_dir`.

## constechr 0.1.0.9006

- [`polygonize_raster()`](https://ncc-cnc.github.io/constechr/reference/polygonize_raster.md)
  gains `dissolve = FALSE`
  ([\#107](https://github.com/NCC-CNC/constechr/issues/107)). The
  default is unchanged: one polygon per cell. `dissolve = TRUE` merges
  all cells with the same value into one feature per value, whether or
  not they touch (a value in separate patches gives one `MULTIPOLYGON`),
  ordered by value, ascending, so `id` numbers the values. Values are
  matched exactly and keep the raster’s stored type (ADR 0019); they are
  not rounded or compared in single precision, as
  [`terra::as.polygons()`](https://rspatial.github.io/terra/reference/as.polygons.html)’s
  own `dissolve = TRUE` does.
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  and
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  are unchanged.

## constechr 0.1.0.9005

- [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  without `dir` makes repeated list names unique with
  [`make.unique()`](https://rdrr.io/r/base/make.unique.html)
  ([\#96](https://github.com/NCC-CNC/constechr/issues/96), ADR 0015).
  Two layers with the same file name in different folders (such as
  `species/rij.rds` and `habitat/rij.rds`), or a layer given twice, were
  both named `rij`, so `x[["rij"]]` returned only the first; now they
  are `rij` and `rij.1`, in the order of `layers`. Names change only for
  repeated file names; written files are unaffected.

## constechr 0.1.0.9004

- [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)’s
  `cells` argument has a default, `"centre"` (cells whose centre is
  inside the AOI, terra’s and GDAL’s own default), instead of being
  required ([\#106](https://github.com/NCC-CNC/constechr/issues/106),
  ADR 0008). No existing call changes its result, since every call had
  to name `cells`.
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  and
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  keep their default, `cells = "touches"`.

## constechr 0.1.0.9003

- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  checks that the AOI’s geometries are valid
  ([`sf::st_is_valid()`](https://r-spatial.github.io/sf/reference/valid.html)),
  in the target CRS before the dissolve, and stops with a clear error
  naming the invalid features and why, suggesting
  [`sf::st_make_valid()`](https://r-spatial.github.io/sf/reference/valid.html)
  ([\#103](https://github.com/NCC-CNC/constechr/issues/103)). Geometries
  are checked, not repaired. Before, an invalid AOI failed with a GEOS
  error in
  [`sf::st_union()`](https://r-spatial.github.io/sf/reference/geos_combine.html),
  or, for a single invalid feature, was passed on as is.
  [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)
  and the other functions that read an AOI with
  [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  check it too.
- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  and
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  accept a geometry collection that holds only polygons or
  multipolygons, as one multipolygon of its polygons
  ([\#103](https://github.com/NCC-CNC/constechr/issues/103)). A
  collection holding points or lines is still an error, so nothing is
  dropped silently.
- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  documents how to use the bounds of a raster or other spatial object
  (`read_aoi(sf::st_bbox(r))`), and
  [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)
  documents that a small part of an AOI in several parts can get no
  cells without a warning.

## constechr 0.1.0.9002

### Breaking changes

Removed outright, without a deprecation period, by the owner’s decision
while constechr is 0.x
([\#102](https://github.com/NCC-CNC/constechr/issues/102), ADR 0026).
Passing a removed argument is an “unused argument” error.

- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  no longer has a `union` argument: an AOI is always dissolved into one
  area (one row, one polygon or multipolygon, no attributes). To read
  features with their attributes, use
  [`read_layer()`](https://ncc-cnc.github.io/constechr/reference/read_layer.md)
  and
  [`sf::st_transform()`](https://r-spatial.github.io/sf/reference/st_transform.html).
- [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  no longer has an `aoi_union` argument, and requires the AOI to be one
  feature: an AOI of several features, accepted before, is now an error,
  raised before anything is written. Dissolve them first, for example
  with
  [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md).
  `aoi_file` is that feature with its attributes, reprojected to the
  template’s CRS; a path is read with
  [`read_layer()`](https://ncc-cnc.github.io/constechr/reference/read_layer.md)’s
  reader. With a one-feature AOI and the defaults, the outputs are
  unchanged.

### Other changes

- [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  checks its
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  arguments itself, before reading the AOI, so errors about them, and
  about the AOI, name
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  and its `aoi` argument.

## constechr 0.1.0.9001

- New
  [`read_layer()`](https://ncc-cnc.github.io/constechr/reference/read_layer.md)
  reads one layer of a vector file or folder as `sf`, as stored
  ([\#104](https://github.com/NCC-CNC/constechr/issues/104)): by name or
  position with `layer`, or the first layer by default, with a message
  naming it when the source has others. `...` is passed to
  [`sf::st_read()`](https://r-spatial.github.io/sf/reference/st_read.html)
  (for example `query`). Nothing is reprojected or changed. Missing
  files, sources GDAL cannot open, missing layers, layer positions out
  of range and layers with no geometries are clear errors. It is in a
  new “Vector layers” family.
- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  reads files through
  [`read_layer()`](https://ncc-cnc.github.io/constechr/reference/read_layer.md).
  A path to a source with more than one layer and no `<path>/<layer>`
  now reads its first layer, with a message, instead of being an error.
  Other files read as before.

## constechr 0.1.0

First release ([\#28](https://github.com/NCC-CNC/constechr/issues/28)).
It has functions for what wtw-data-prep2 does to make a Where To Work
project’s planning units and extract NAT_DATA layers for them. Tools
install it with `pak::pak("NCC-CNC/constechr@v0.1.0")`. Each function
documents its method and has known-answer tests; the entries for the
development versions below give the detail, and the ADRs in
`docs/decisions/` the reasons.

Building blocks, with no use-case conventions:

- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  reads an area of interest from `sf` or `SpatVector` polygons, a file
  or bounds, optionally reprojected and dissolved.
- [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)
  rasterizes an AOI onto a template, onto coarser cells that nest in it,
  or onto a new grid, with an explicit cell rule (`"touches"` or
  `"centre"`).
- [`align_raster()`](https://ncc-cnc.github.io/constechr/reference/align_raster.md)
  puts a one-layer raster onto a template’s grid with
  [`terra::project()`](https://rspatial.github.io/terra/reference/project.html).
- [`polygonize_raster()`](https://ncc-cnc.github.io/constechr/reference/polygonize_raster.md)
  turns each cell with a value into its own square polygon.
- [`read_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/read_rij_matrix.md)
  reads a raster or a prebuilt `.rds` file as an rij matrix on a
  template.
- [`clip_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/clip_rij_matrix.md)
  keeps an rij matrix’s columns in an AOI raster and drops rows with no
  values there.
- [`rij_matrix_to_raster()`](https://ncc-cnc.github.io/constechr/reference/rij_matrix_to_raster.md)
  rebuilds rasters from an rij matrix on the AOI raster’s extent.
- [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)
  writes a raster’s layers to GeoTIFFs, one per layer or one multi-band
  file.
- [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  extracts many layers (GeoTIFFs or rij matrices) for an AOI, in memory
  or to files.

NAT_DATA use-case functions:

- [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
  opens the national 1 km template raster, `_1km/idx.tif`.
- [`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md)
  reads the layer catalogue, `WTW_NAT_PREP_METADATA.csv`, ready for
  [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md).
- [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  makes an AOI’s 1 km planning units on the national template.

Where To Work (WTW) use-case functions, wtw-data-prep2’s steps 01 to 03:

- [`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md)
  and
  [`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)
  create a WTW project’s folders.
- [`create_dataprep_template()`](https://ncc-cnc.github.io/constechr/reference/create_dataprep_template.md)
  and
  [`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md)
  write its `dataprep/dataprep.csv` template.
- [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  writes its `aoi/aoi.shp`, `aoi/pu_1km.shp` and `aoi/pu_1km.tif`.
- [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  extracts the NAT_DATA layers into its `tifs/` folder.

With their defaults, the WTW functions write the same files as
wtw-data-prep2 on the test fixtures and on a real project. The main
intended differences from wtw-data-prep2’s code:

- Rules that were implicit are arguments: the AOI cell rule (`cells`,
  not a 1000 m buffer), the resampling method, data types, file names,
  band names and planning-unit values, with the old values as defaults.
- Inputs are checked before anything is read or written: rasters off the
  template’s grid, AOIs that do not overlap it, missing files, values a
  data type cannot store and clashing outputs are errors that name the
  input, and a failed write leaves no new files.
- Dropped features and skipped layers are named in messages, and every
  AOI cell that is not `NA` counts when clipping an rij matrix (not only
  values above 0).
- Rasters are aligned with terra, not `gdalwarp` (ADR 0007): the output
  carries the template’s CRS and exact grid, and a few edge cells can
  differ when reprojecting.
- Raster values keep their stored type (ADR 0019), so `NCCID` is an
  integer.
- `aoi/pu_1km_align.tif` is no longer written by default (`align_file`
  writes it).

## constechr 0.0.0.9018

- [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)’s
  `datatype` argument is renamed `raster_datatype`, and it has two new
  arguments for `raster_file`
  ([\#79](https://github.com/NCC-CNC/constechr/issues/79)):
  `raster_value` (default `1`), the value of the planning units, and
  `raster_name` (default `"layer"`), the name of its band, which were
  fixed in the code.
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  has `align_name` (default `"layer"`), the name of `align_file`’s band.
  The defaults are the old values, so the files are unchanged. As for
  `align_value`, a `raster_value` that `raster_datatype` cannot store
  (outside its range or its NoData value, such as 255 as `INT1U`) is an
  error before the AOI is read. Calls passing `datatype` must use
  `raster_datatype`; calls passing `overwrite` (in
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md))
  or `round_int` or later arguments (in
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md))
  by position must name them. Decisions in ADR 0018 and ADR 0020.

## constechr 0.0.0.9017

- [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  has two new arguments for the optional aligned planning-unit file
  ([\#76](https://github.com/NCC-CNC/constechr/issues/76)):
  `align_value` (default `1`) and `align_datatype` (default `"INT1U"`),
  the value of the planning units in `align_file` and its data type,
  which were fixed in the code. The defaults are the old values, so
  results are unchanged. A value the data type cannot store (outside its
  range or its NoData value, such as 255 as `INT1U`) is an error before
  any layer is read. The two follow `align_file`, before `round_int`, so
  calls passing `round_int` or later arguments by position must name
  them. Decision in ADR 0020.

## constechr 0.0.0.9016

- New
  [`create_dataprep_template()`](https://ncc-cnc.github.io/constechr/reference/create_dataprep_template.md)
  and
  [`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md)
  write the `dataprep/dataprep.csv` template of wtw-data-prep2’s step 01
  ([\#27](https://github.com/NCC-CNC/constechr/issues/27)):
  `create_dataprep_template(project_dir)` writes a CSV of the columns in
  `columns` with a row of their descriptions, and returns its path.
  [`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md)
  is the default, wtw-data-prep2’s eight columns and descriptions.
  `file` (relative to `project_dir`, default `"dataprep/dataprep.csv"`)
  and `overwrite` (default `TRUE`, as today) are arguments; `columns`
  also takes column names only, or a data frame written as it is.
  Written with [`write.csv()`](https://rdrr.io/r/utils/write.table.html)
  as UTF-8, `NA` as empty fields. Decisions in ADR 0023. With the
  defaults it writes the same file as wtw-data-prep2’s
  `create_project_folder()`, byte for byte.

## constechr 0.0.0.9015

- New
  [`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md)
  and
  [`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)
  are wtw-data-prep2’s step 01 folders
  ([\#26](https://github.com/NCC-CNC/constechr/issues/26)):
  [`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md)
  creates a WTW project folder and the folders in `folders`, keeping
  existing folders and files, and returns their paths.
  [`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)
  is the default list, the 32 folders wtw-data-prep2’s
  `create_project_folder()` creates; with `layers` (a NAT_DATA catalogue
  from
  [`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md)),
  the theme and weight folders are `tifs/<subdir>` for its layers
  instead, the folders
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  writes to. Decisions in ADR 0021. The `dataprep/dataprep.csv` template
  step 01 also writes is not written (it is
  [\#27](https://github.com/NCC-CNC/constechr/issues/27)).

## constechr 0.0.0.9014

- New
  [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  is wtw-data-prep2’s step 03 in one call
  ([\#25](https://github.com/NCC-CNC/constechr/issues/25)):
  [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
  and
  [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  with the NAT_DATA catalogue
  ([`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md),
  `path_column = "file"`), writing each layer to
  `<project_dir>/tifs/<subdir>/<prefix><feature>.tif` with its catalogue
  prefix and data type. `aoi_raster` defaults to the project’s
  `aoi/pu_1km.tif` and also takes the raster
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  returns; `layers`, `tifs_dir`, `round_int`, `multiband`, `drop_empty`,
  `overwrite` and `progress` (a short message per layer by default) are
  arguments. Decisions in ADR 0020. With the defaults it writes the same
  `tifs/` files as wtw-data-prep2’s `natdata()`, on the test fixtures
  and on a real project. Intended change: `aoi/pu_1km_align.tif` is no
  longer written by default, since nothing reads it;
  `align_file = "aoi/pu_1km_align.tif"` writes it as before (1s on the
  national template’s grid, `INT1U`).

## constechr 0.0.0.9013

- Raster values keep their stored type
  ([\#67](https://github.com/NCC-CNC/constechr/issues/67), ADR 0019), a
  change to results in type, not value.
  [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)
  returns cell numbers as integers, the template’s values as integers
  when the template stores integers (an `INT*` data type, as NAT_DATA’s
  `idx.tif`) and doubles when it stores floats, and a constant in its
  own type (`1L` or `1`).
  [`polygonize_raster()`](https://ncc-cnc.github.io/constechr/reference/polygonize_raster.md)
  returns an integer `value` column when the raster stores integers
  ([`terra::is.int()`](https://rspatial.github.io/terra/reference/is.bool.html))
  and a double column otherwise. So
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)’s
  `NCCID` is an integer for `idx.tif` and for `index = "cell"`, and
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  writes `pu_1km.shp`’s `NCCID` as an integer field, `N(9,0)`, as
  wtw-data-prep2 does (it was a real field). Integers beyond R’s integer
  range (`INT4U` and larger) stay doubles.

## constechr 0.0.0.9012

- New
  [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  is wtw-data-prep2’s step 02 in one call
  ([\#24](https://github.com/NCC-CNC/constechr/issues/24)):
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md),
  then, with `project_dir`, the WTW project’s `aoi/aoi.shp`,
  `aoi/pu_1km.shp` and `aoi/pu_1km.tif` (1 in every planning unit,
  `INT1U`, through
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)).
  `project_dir = NULL` (the default) writes nothing. The file names
  (relative to `project_dir`, `NULL` to skip one), `datatype` and
  `overwrite` are arguments, and
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)’s
  arguments pass through. `aoi_union = FALSE` (the default) writes the
  input AOI’s features and attributes in the template’s CRS, as today;
  `TRUE` writes the dissolved AOI. `trim = TRUE` (the default) trims
  both the returned raster and `pu_1km.tif` to the planning units,
  today’s extent; `FALSE` keeps the AOI’s box. The returned list is
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)’s,
  except the raster’s extent. Decisions in ADR 0018. With the defaults
  it writes the same files as wtw-data-prep2’s `aoi_to_grid()`, on the
  test fixtures and on a real AOI. Differences in storage only:
  `pu_1km.shp`’s `NCCID` field is a real number, not an integer (same
  values; an integer since
  [\#67](https://github.com/NCC-CNC/constechr/issues/67)), and each
  square’s vertices start at another corner.

## constechr 0.0.0.9011

- New
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  makes an AOI’s NAT_DATA 1 km planning units
  ([\#23](https://github.com/NCC-CNC/constechr/issues/23)):
  [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  in the national template’s CRS,
  [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)
  on
  [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
  (`cells = "touches"` by default) and
  [`polygonize_raster()`](https://ncc-cnc.github.io/constechr/reference/polygonize_raster.md),
  returning `list(aoi, aoi_raster, polygons)` and writing nothing.
  `index` chooses what `NCCID` holds: `"template"`, the `idx.tif` value
  (default), or `"cell"`, the terra cell number. `order` chooses the
  polygon and `PUID` order: `"value"`, sorted by `NCCID` (default), or
  `"cell"`, terra’s cell order. Decisions in ADR 0017. With the defaults
  it gives the same `NCCID`, `PUID` and polygons as wtw-data-prep2’s
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md),
  on the test fixtures and on a real AOI. Intended changes from that
  code: the raster holds the `NCCID`s, not 1s, on the AOI’s extent; the
  polygons’ columns are `NCCID`, `PUID`, `geometry` (not `NCCID`,
  `geometry`, `PUID`); the AOI is dissolved into one polygon without
  attributes; and the “touches” rule is explicit, not reached through a
  1000 m buffer and a mask.

## constechr 0.0.0.9010

- New
  [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
  opens the national 1 km template raster in a NAT_DATA folder,
  `_1km/idx.tif` by default
  ([\#22](https://github.com/NCC-CNC/constechr/issues/22)).
- New
  [`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md)
  reads NAT_DATA’s layer catalogue, `WTW_NAT_PREP_METADATA.csv` by
  default, keeping only active layers by default
  ([\#22](https://github.com/NCC-CNC/constechr/issues/22)). Every
  catalogue column is kept as it is; `file` (each layer’s full path) and
  `subdir` (a copy of its folder, `path`) are added, so the table goes
  straight to `extract_layers(path_column = "file")`. Column names are
  trimmed of spaces and a byte order mark. Decisions in ADR 0016. It
  replaces the catalogue reading in wtw-data-prep2’s `natdata()`, and
  with
  [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  writes the same files on the test fixtures.
- [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)’s
  per-layer `type` column (`"auto"`, `"raster"`, `"rij"`) is renamed
  `format`, so a catalogue’s own `type` column (such as NAT_DATA’s
  `include`, `theme`, `weight`) is ignored instead of failing
  ([\#22](https://github.com/NCC-CNC/constechr/issues/22), ADR 0016).
  Tables with a `type` column for this must rename it.
- [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  gains `path_column`, the name of the `layers` column of file paths;
  the default, `"path"`, keeps its behaviour
  ([\#22](https://github.com/NCC-CNC/constechr/issues/22)).

## constechr 0.0.0.9009

- New
  [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  extracts many data layers on a template for an AOI
  ([\#21](https://github.com/NCC-CNC/constechr/issues/21)): each layer
  (a GeoTIFF on the template or an `.rds` rij matrix) is read, clipped
  to the AOI and rebuilt as rasters on the AOI raster’s extent, then
  returned in memory or, with `dir`, written to
  `<dir>/<subdir>/<prefix><feature>.tif` (or one multi-band
  `<prefix><layer file name>.tif` per layer with `multiband = TRUE`).
  `layers` is a vector of paths or a table with `path` and optional
  `prefix`, `datatype`, `subdir` and `type` columns that override the
  arguments per layer. Missing files, unknown types, rasters off the
  grid, missing data types and clashing output files are found before
  any layer is read; empty features and layers are dropped and named in
  messages; an optional `progress(i, n, layer)` callback reports
  progress. Decisions in ADR 0015. It replaces the loop in
  wtw-data-prep2’s `natdata()` and writes the same files on the test
  fixtures and on NAT_DATA layers. Intended changes from that code:
  checks before extracting, messages for dropped features and skipped
  layers, errors that name the layer, and output folders created as
  needed.
- [`rij_matrix_to_raster()`](https://ncc-cnc.github.io/constechr/reference/rij_matrix_to_raster.md)
  now builds its rasters through the same internal helpers as
  [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md);
  its results are unchanged.

## constechr 0.0.0.9008

- New
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)
  writes the layers of a raster to files: one GeoTIFF per layer,
  `<dir>/<prefix><layer name>.tif`, or all layers to one multi-band
  file, `filename` or, for a raster read from one file,
  `<dir>/<prefix><source file stem>.tif`
  ([\#20](https://github.com/NCC-CNC/constechr/issues/20)). A one-layer
  raster can go straight to `filename`. `datatype = NULL` uses each
  layer’s stored data type; `round_int = TRUE` rounds halves away from
  zero before integer types (`FALSE` keeps terra’s truncation) and
  floats are never rounded. All output paths are checked before anything
  is written, and files a failed call created are removed. Decisions in
  ADR 0014. It is the writing half of wtw-data-prep2’s
  `rij_to_raster()`, and writes the same files on the test fixtures and
  on NAT_DATA layers. Intended changes from that code: layer names that
  cannot be file names, an output that is the input’s own file, and
  existing files with `overwrite = FALSE` are errors, and a failed call
  leaves no new files.
- [`align_raster()`](https://ncc-cnc.github.io/constechr/reference/align_raster.md)
  now writes through the same internal writer as
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md);
  its results are unchanged.

## constechr 0.0.0.9007

- New
  [`rij_matrix_to_raster()`](https://ncc-cnc.github.io/constechr/reference/rij_matrix_to_raster.md)
  turns the rows of an rij matrix clipped to an AOI back into rasters on
  the template’s grid, one layer per row, cropped to the AOI raster’s
  extent and held in memory
  ([\#19](https://github.com/NCC-CNC/constechr/issues/19)). Decisions in
  ADR 0013. It is the building half of wtw-data-prep2’s
  `rij_to_raster()`, and gives the same rasters before rounding and
  writing on the test fixtures and on NAT_DATA layers. Intended changes
  from that code: values are not rounded and no files are written (that
  moves to
  [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)),
  an rij matrix with no rows is an error instead of returning `NULL`,
  and the national template is not copied in memory for each layer.

## constechr 0.0.0.9006

- New
  [`clip_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/clip_rij_matrix.md)
  keeps the columns of an rij matrix that fall in an AOI raster on the
  template’s grid, and by default drops the rows with no values there,
  naming them in a message
  ([\#18](https://github.com/NCC-CNC/constechr/issues/18)). Decisions in
  ADR 0012. It replaces wtw-data-prep2’s `rij_clip()`, without the
  `"AOI"` and `"Idx"` rows, and gives the same matrices as its data rows
  on the test fixtures and on NAT_DATA layers. Intended changes from
  that code: every AOI cell that is not `NA` counts (not only values
  above 0), a row is kept if any value in the AOI is not 0 (not if its
  sum is above 0, which dropped negative values), an AOI of one cell
  works, dropped rows are reported, and an AOI raster off the template’s
  grid is an error.
- The error for repeated row names in
  [`read_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/read_rij_matrix.md)
  now reads “The row names of the rij matrix from `x` must be unique”.

## constechr 0.0.0.9005

- New
  [`read_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/read_rij_matrix.md)
  reads one data layer as an rij matrix on a template: one row per
  feature, one column per template cell with data
  ([\#17](https://github.com/NCC-CNC/constechr/issues/17)). A raster on
  the template’s grid (a GeoTIFF path or a `SpatRaster`) is converted
  with
  [`prioritizr::rij_matrix()`](https://prioritizr.net/reference/rij_matrix.html);
  a prebuilt `.rds` rij matrix is read as it is. `type = "auto"` chooses
  by file extension. Decisions in ADR 0011. It replaces the layer
  reading in wtw-data-prep2’s `natdata()`, which gives the same matrices
  on the test fixtures and on NAT_DATA layers. Intended changes from
  that code: a raster off the template’s grid, an `.rds` file with the
  wrong number of columns, and missing or repeated row names are errors,
  and a file whose extension is neither `.tif`, `.tiff` nor `.rds` needs
  `type`, instead of being read as an `.rds` file.
- Matrix moves from `Suggests` to `Imports`; prioritizr is added to
  `Suggests`, needed only to convert rasters to rij matrices.

## constechr 0.0.0.9004

- New
  [`align_raster()`](https://ncc-cnc.github.io/constechr/reference/align_raster.md)
  puts any one-layer raster onto a template raster’s grid (CRS, extent,
  resolution) with
  [`terra::project()`](https://rspatial.github.io/terra/reference/project.html)
  ([\#16](https://github.com/NCC-CNC/constechr/issues/16)).
  `filename = NULL` writes `<input>_align.tif` beside a file input and
  keeps an in-memory input in memory; `resample` sets the method
  (`"near"` by default); `datatype = NULL` uses the input file’s data
  type. Decisions in ADR 0007 and ADR 0010. It replaces wtw-data-prep2’s
  `align_pu()` (`gdalUtilities::gdalwarp()`), which gives the same cells
  and values on the test fixtures and on a real AOI on the national
  template. Intended changes from `align_pu()`:
  - the output carries the template’s CRS (WKT), not gdalwarp’s
    “unknown” CRS label from a PROJ string;
  - the grid is the template’s exactly, not off by less than a
    nanometre;
  - when reprojecting, a few cells at the input’s edge can differ,
    because terra transforms exactly where `gdalwarp` uses an
    approximate transformer by default;
  - cells outside an input with no NoData value are `NA`, not 0;
  - values written as an integer type are rounded, not truncated, which
    matters only for methods other than `"near"`;
  - an input that does not overlap the template is an error.

## constechr 0.0.0.9003

- New
  [`polygonize_raster()`](https://ncc-cnc.github.io/constechr/reference/polygonize_raster.md)
  turns each cell of a one-layer raster that has a value into its own
  square polygon, as an `sf` layer
  ([\#15](https://github.com/NCC-CNC/constechr/issues/15)). `value`
  names the value column (default: the layer name) and `id` optionally
  adds a 1 to n column. It replaces the polygonizing in wtw-data-prep2’s
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  ([`terra::as.polygons()`](https://rspatial.github.io/terra/reference/as.polygons.html),
  `NCCID`, `PUID`), which gives the same polygons, values and `PUID`s on
  the test fixtures with `value = "NCCID", id = "PUID"`. Intended
  changes from that code: equal neighbouring values are never merged
  (`dissolve = FALSE`), and polygons are in terra’s cell order (row by
  row from the top-left), not sorted by value, so on a template numbered
  from the bottom-left (such as `idx.tif`) the `PUID`s run from the top
  row down.

## constechr 0.0.0.9002

- New
  [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)
  rasterizes an AOI onto a template raster, onto coarser cells that nest
  in the template’s, or onto a new grid at a given resolution
  ([\#14](https://github.com/NCC-CNC/constechr/issues/14)). `cells`
  (`"touches"` or `"centre"`) is required. `value` is `"index"` (the
  terra cell number in the template or coarse grid, the default),
  `"template"` (the template’s own values) or a constant; `drop_na`
  drops AOI cells where the template is `NA` (the default);
  `crop = FALSE` returns the full grid. Decisions in ADR 0008. It
  replaces the rasterizing in wtw-data-prep2’s
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  (a 1000 m buffer,
  [`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html),
  multiply by the template, mask to the AOI), which gives the same cells
  as `cells = "touches"` on the test fixtures. Intended changes from
  that code: the cell rule is an explicit argument instead of a buffer
  and terra defaults, and an AOI that does not overlap the template is
  an error instead of an empty result.

## constechr 0.0.0.9001

- New
  [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  reads an area of interest from `sf` or `SpatVector` polygons, a file
  (shapefile, GeoPackage, GeoJSON, `<gdb>/<layer>`) or bounds, with
  optional reprojection and dissolve
  ([\#13](https://github.com/NCC-CNC/constechr/issues/13)). It replaces
  the inline AOI reading in wtw-data-prep2’s `aoi_to_grid()` and
  [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  ([`sf::read_sf()`](https://r-spatial.github.io/sf/reference/st_read.html)
  then
  [`sf::st_transform()`](https://r-spatial.github.io/sf/reference/st_transform.html)).
  Intended changes from that code: by default the AOI is dissolved into
  one feature without attributes (`union = TRUE`; `union = FALSE` keeps
  the features as before), Z and M coordinates are dropped, and the
  geometry column is always named `geometry`.
- sf and terra move from `Suggests` to `Imports`, with assertthat and
  cli for argument checks.

## constechr 0.0.0.9000

- Test fixtures (`tests/testthat/helper-fixtures.R`) and example files
  in `inst/extdata/` (a 10 x 10 template raster, an AOI and an rij
  matrix) for known-answer tests and examples
  ([\#11](https://github.com/NCC-CNC/constechr/issues/11)).
- Initial package setup.
