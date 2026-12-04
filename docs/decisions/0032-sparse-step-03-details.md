# Sparse step 03: the details ADR 0031 left open

## Status

Accepted (issue #162, 2026-12-04)

## Context

ADR 0031 and `docs/design/02_sparse-wtw-inputs.md` specify
`extract_wtw_natdata_sparse()`, the sparse format's step 03, and the
issue (#162) its method. Building it raised a few smaller choices they do not
settle: how `layers.csv` stores doubles, what a layer without a data type
or type does, how a GeoTIFF layer without a folder is grouped, and what an
AOI without planning units does.

## Decision

1. **Doubles in `layers.csv` and `dropped_layers.csv`** are written with
   the fewest significant digits, 15 to 17, that `utils::read.csv()` reads
   back as the same double, and the `values` column holds the distinct
   values in that form, separated by commas without spaces. `write.csv()`'s
   15 digits lose `FLT4S` values such as 0.10000000149011612, which
   wtw-data-prep2's step 05 compares with `identical()` (issue #162's
   comment). The fewest digits keep values such as 0.2 readable, where
   `%.17g` would write 0.20000000000000001.
2. **Data types**: a GeoTIFF layer without a `datatype` takes its file's
   stored type, as `extract_wtw_natdata()` writes it. An `.rds` layer
   without one is an error: the standard format infers a type per feature
   from its values (ADR 0027), which the sparse format does not copy, and
   NAT_DATA's catalogue gives every layer a type.
3. **Groups**: a GeoTIFF layer needs a `type`, which names its group; its
   group is `<type>_<last folder of subdir>`, or `<type>` alone when
   `subdir` is empty. Group names and files must be unique (ignoring
   case), and so must `.rds` file names, as each is its own group.
4. **`max_values`** (default 5) is an argument passed to
   `rij_layer_stats()`, not a fixed value, per the rule on hard-coded
   values; 5 is what wtw-data-prep2's step 05 expects.
5. **No planning units**: an `aoi_raster` with no cell where the template
   has data is an error before anything is written, since every layer
   would be dropped.
6. **Presence-only layers** (every stored value 1) skip conversion, which
   would not change them in any data type, to save memory nationally.

## Consequences

- `layers.csv` reads back exactly, so step 04's and step 05's statistics
  equal those of the matrices.
- A catalogue row without a data type or type fails before any layer is
  read, with an error naming its file.
- The example catalogue in `inst/extdata/natdata` has two layers named
  `T_cover` (a feature of `features.rds` and the theme layer `cover.tif`),
  so the example and most tests extract a subset of its layers or change a
  prefix.
