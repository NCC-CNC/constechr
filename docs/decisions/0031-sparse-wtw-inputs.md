# Sparse WTW inputs: a second output format with shared rules

## Status

Accepted (issue #158, 2026-12-04); decisions 4 and 5 amended by ADR 0035
(issue #180, 2026-12-10): no `groups.csv` or `format_version.txt`.

## Context

wtw-data-prep2 builds a WTW project as one GeoTIFF per layer (step 03),
metadata from those GeoTIFFs (step 04), then a dense `attribute.csv.gz`
(step 05). Nationally (11,010,932 planning units, about 8,050 layers, 1.9
billion non-zero values) that cannot be built: step 05's dense table alone
would be about 0.7 to 1.7 TB. Scripted WTW workflows (prioritizr, or
wheretowork's `min_set_result()` from a script) need national or AOI inputs
as sparse matrices, and prototype scripts showed these build from NAT_DATA
in minutes (national: 4.2 minutes, 19.8 GB peak memory).

wtw-data-prep2 will offer both formats, chosen in `setup.toml`. Everything
except the storage format must be identical between them: the same layers,
names, values, goals and metadata. The prototypes kept unrounded values and
matched goals themselves, so they already drifted from the standard format.

Step 04's WTW metadata rules (`create_wtw_metadata()`) were left in
wtw-data-prep2 by the inventory. CLAUDE.md requires a design note or ADR to
widen scope. The spec is in `docs/design/02_sparse-wtw-inputs.md`.

## Decision

1. **A second, sparse output format** of the WTW data prep, national or for
   an AOI. No AOI is for the sparse format only. The standard format's
   outputs do not change.
2. **Shared rules live in constechr**, so the two formats cannot drift:
   data type conversion, the step 03 rules for dropping features, step
   04's metadata rules, step 05's rules (drop zero-sum layers, theme
   rename, weight clamp, include and exclude classification), layer names,
   planning units and the boundary. Step 04's rules move into constechr as
   the use-case function `wtw_layer_metadata()`, with
   `read_natdata_species_metadata()` for the species spreadsheet; it works
   on per-layer statistics, so both formats call it, the standard on
   statistics read from its GeoTIFFs and the sparse on `rij/layers.csv`.
   The new building blocks are `convert_to_datatype()` and
   `rij_layer_stats()`; the sparse steps are the use-case functions
   `extract_wtw_natdata_sparse()` (step 03) and
   `write_wtw_sparse_project()` (step 05).
3. **Conversion matches terra's write exactly**: values become what writing
   a GeoTIFF of the catalogue's `datatype` and reading it back gives.
   Integer types round halves away from zero (as `round_int = TRUE`, ADR
   0014; not base R `round()`), `FLT4S` keeps single precision, and values
   a type cannot hold become NoData. Features emptied by conversion are
   kept through step 04, as the standard writes them as all-zero GeoTIFFs,
   and dropped in step 05 with the zero-sum layers.
4. **File layout**: the outputs go in the project's `wtw` folder by default
   (`<project_dir>/wtw/`), and step 03's intermediate files in
   `<project_dir>/rij/`. Planning unit j is column j of every matrix and
   value j in `planning_units.tif`; `pu_cells.rds` maps planning units to
   template cells. Matrices are one `dgCMatrix` per NAT_DATA `.rds` file
   (`species/<stem>.rds`) and per catalogue `type` and folder for GeoTIFF
   layers (`<type>_<folder>.rds`), with `groups.csv`, `layers.csv`,
   `dropped_layers.csv` and `boundary.rds`. `groups.csv` and `layers.csv`
   keep the prototype columns existing scripts read.
5. **Format version**: `format_version.txt` holds the layout's version,
   `1`. A change to the layout that readers would notice raises it.

## Consequences

- Parity between the formats is testable: for the same AOI, every layer's
  name, values, goal and metadata must agree, and any difference is a bug.
  The reference is a standard project, not the prototype outputs.
- constechr takes on WTW metadata rules (legends, colours, labels, goals)
  that wtw-data-prep2 kept; wtw-data-prep2 drops its copy once it moves to
  v0.5.0, the release at the end of the milestone (issue #163).
- The WTW app cannot read the sparse format until wheretowork supports it;
  the format version lets readers detect later layout changes.
- Memory: national `.rds` files are used without copies, so peak memory is
  about twice the largest file (about 21 GB for `ncc_sdm`).
