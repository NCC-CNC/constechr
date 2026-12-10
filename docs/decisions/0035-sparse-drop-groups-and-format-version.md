# Sparse projects drop groups.csv and format_version.txt

## Status

Accepted (issue #180, 2026-12-10). Amends ADR 0031 (decisions 4 and 5)
and ADR 0033 (decisions 3 and 5).

## Context

`write_wtw_sparse_project()` wrote `groups.csv` (one row per matrix) and
`format_version.txt` (the layout's version, `1`) beside `layers.csv`
(ADR 0031, ADR 0033). `groups.csv` was kept because prototype scripts
read its columns.

`layers.csv` already holds what readers use from `groups.csv`: its
`group`, `file` and `type` columns per layer, so `unique(layers$file)`
lists the current matrices, and the group counts follow from it. Only
`nnz` and `presence_only` are not in `layers.csv`, and nothing reads them.
wtw-data-prep2, the only consumer, read `groups.csv` in one test helper
only. Nothing reads `format_version.txt`; the constechr version a tool
pins (ADR 0004) already records the layout it wrote.

## Decision

1. `write_wtw_sparse_project()` no longer writes `groups.csv` or
   `format_version.txt`. Its other outputs are unchanged.
2. `layers.csv`'s `file` column is the list of matrices: a reader loads
   `unique(layers$file)`, which, like `groups.csv` did, leaves out matrices
   of an earlier run that this run does not write.
3. A group's several types (ADR 0033, decision 3) are read from
   `layers.csv`'s `type` per layer.

## Consequences

- Fewer files and less code for one source of truth; the matrices and
  `layers.csv` cannot disagree with a third file.
- A script that reads `groups.csv` or `format_version.txt` must change to
  `layers.csv` (wtw-data-prep2 does so in its sparse tests).
- A group's `nnz` and `presence_only` are no longer written; a reader that
  wants them computes them from the matrix (`length(x@x)`, all values 1).
- A later layout change is detected only from the constechr version, so
  it is called out in `NEWS.md`.
