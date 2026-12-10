# Sparse step 05: the details ADR 0031 left open

## Status

Accepted (issue #163, 2026-12-04); decisions 3 and 5 amended by ADR 0035
(issue #180, 2026-12-10): `groups.csv` is no longer written. Decision 8
amended by ADR 0036 (issue #182, 2026-12-10): `layers.csv` no longer has
a `values` column.

## Context

ADR 0031 and `docs/design/02_sparse-wtw-inputs.md` specify
`write_wtw_sparse_project()`, the sparse format's step 05, and issue #163
its method, mirroring wtw-data-prep2's `build_wtw_project()` and
wheretowork's `new_dataset_from_auto()`. Building it raised a few smaller
choices they do not settle: how the metadata file's encoding is guessed
without readr, which checks go beyond step 05's, what the dropped layers'
reasons and the `groups.csv` columns hold, and how the boundary's unit
factor is found.

## Decision

1. **Reading the metadata**: every column as text, empty fields and `NA`
   as missing, spaces around unquoted fields trimmed, as step 05's
   `readr::read_csv()` reads the values it uses. readr is not a
   dependency, so the encoding is guessed from the bytes: UTF-8 (with or
   without a byte order mark) when they are valid UTF-8, otherwise
   Windows-1252, which Excel writes on Windows. A data frame, such as
   `wtw_layer_metadata()` returns, is accepted too.
2. **Checks**: step 05's checks 1 to 3, with errors naming the rows. Also
   errors, since step 05 would fail later or write a broken project: a
   `File` on two metadata rows, a `Goal` that is not a number, and two
   layers with the same name after the theme rename. Check 4 (manual
   legends) stays with the caller, which has `layers.csv`'s `values` and
   `n_values` for it, as wtw-data-prep2 does.
3. **Rules follow the metadata's `Type`**, so a user's edit of a type
   carries through as in the standard format. A group whose layers end up
   with several types lists them in `groups.csv`'s `type`, separated by
   `;`.
4. **Dropped layers**: the reason is `"no values after conversion to
   <datatype>"` for a layer with no non-zero value, the issue's wording,
   and `"values sum to 0"` for one whose non-zero values cancel out, so
   the reason is true for both. A layer holding both `Inf` and `-Inf` (a
   sum of `NaN`) is kept: terra's `global(na.rm = TRUE)` sum is not 0 for
   it (terra 1.9), so step 05 keeps it.
5. **`groups.csv`'s `source`** holds the group's NAT_DATA folders (the
   catalogue `path`, `subdir` in `layers.csv`), separated by `;`, not the
   prototype's absolute file paths, so the file does not depend on the
   machine. No script reads it.
6. **Order**: groups in `rij/layers.csv`'s order, layers in metadata order
   within each group, as step 05 orders them. A group with no layer left
   is not written.
7. **Boundary unit**: `terra::linearUnits()` (GDAL's factor of the CRS's
   linear unit to metres) in place of wheretowork's
   `sf::st_crs()$ud_unit` converted with units, which gives the same
   factors without another dependency; 1 when the raster has no CRS, as
   wheretowork then leaves CRS units.
8. **`layers.csv`'s `values`** is the metadata's `Values` field, as the
   design note lists it with the metadata fields; the layers' distinct
   values stay in `rij/layers.csv`.

## Consequences

- A metadata file in another encoding (not UTF-8 or Windows-1252) is read
  wrongly; NAT_DATA and Excel write those two.
- Files of the standard format in the same `output_dir`, and group
  matrices of an earlier sparse run that this run does not write, are
  left as they are; `groups.csv` lists the current matrices.
- If a later terra version sums `Inf` and `-Inf` to `NaN` with `na.rm =
  TRUE`, step 05 would drop such layers and this rule would need to
  follow; the test pins terra's behaviour.
