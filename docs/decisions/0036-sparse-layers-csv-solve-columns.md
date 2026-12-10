# Sparse layers.csv keeps only the columns a solve uses

## Status

Accepted (issue #182, 2026-12-10). Amends ADR 0033 (decision 8).

## Context

`write_wtw_sparse_project()` copied every `wtw-metadata.csv` field into
`layers.csv` and its returned table: `type`, `theme`, `goal` and the
display fields `title` (`Name`), `legend`, `values`, `color`, `labels`,
`unit`, `provenance`, `visible`, `hidden` and `downloadable`. The display
fields are for drawing layers in the WTW app; the standard format carries
them in its `-configs.yaml` for that. A scripted solve with the sparse
inputs does not read them, and neither does wtw-data-prep2 beyond a test
that they were copied. They are copies of `wtw-metadata.csv`, which is
this function's input and stays in the project.

## Decision

1. `layers.csv` and the returned table hold, in order: `group`, `file`,
   `row`, `name`; from the metadata `type`, `theme`, `goal` and
   `metadata_file`; then the statistics `n_pu`, `total`, `min_nonzero`,
   `max` and `n_values`.
2. The display fields are not copied. A reader that wants them joins
   `layers.csv`'s `metadata_file` to the metadata's `File`.
3. The metadata input is unchanged: it still needs every
   `wtw-metadata.csv` column, as step 05 reads it, and `Name` still names
   layers in error messages.
4. `layers.csv` stays a CSV: one row of scalars per layer, read straight
   into a data frame, with doubles written at full precision, no yaml
   dependency, and no goal rounding beyond `goal_decimals` (ADR 0034).

## Consequences

- One source of truth for display metadata, and a shorter table
  nationally (about 8,000 rows).
- A script that read a display field from `layers.csv` joins to
  `wtw-metadata.csv` instead.
- Parity with the standard format (ADR 0031) is unchanged: layers, names,
  values and goals still match, and the metadata is the same file.
