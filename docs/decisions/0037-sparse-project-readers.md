# Readers of the sparse WTW project

## Status

Accepted (issue #186, 2026-12-10).

## Context

wtw-solve runs a scripted solve on the sparse project that
`write_wtw_sparse_project()` writes (ADR 0031). Each tool that reads the
project would otherwise keep its own reader, with its own idea of what a
valid project is, and a change to the writer could break them unseen. The
project is several files that must agree: `layers.csv`, the matrices it
lists, `pu_cells.rds` and `boundary.rds`. Nationally the matrices are
large (the species file `ncc_sdm` is about 10 GB), so a reader must not
hold more than one file at a time beyond what it keeps.

## Decision

1. **Two readers in constechr**, next to the writer in
   `R/wtw-sparse-project.R`, so the format's reader and writer change
   together:
   - `read_wtw_sparse_project(wtw_dir)` reads and checks `layers.csv` and
     that the project's files exist, and reads no matrix;
   - `load_wtw_sparse_matrices(wtw_dir, layers, names = NULL)` loads the
     matrices, by type, with the boundary and planning units.
2. **`wtw_dir` is the project's output folder** (`<project_dir>/wtw` by
   default), not `project_dir` and `output_dir`: a solving tool is given
   the sparse folder, wherever it is.
3. **`read_wtw_sparse_project()` checks**: the files `layers.csv`,
   `boundary.rds`, `planning_units.tif` and `pu_cells.rds`; the columns
   `file`, `row`, `name`, `type`, `theme` and `goal`; that every file in
   `unique(file)` exists; that each file's rows are 1 to n, once each;
   that names are given and unique; that types are `theme`, `weight`,
   `include` or `exclude`; and that the number columns hold numbers. It
   returns `layers.csv` typed as the writer returns its table, other
   columns kept as text.
4. **`load_wtw_sparse_matrices()` checks as it reads**: `pu_cells.rds` is
   a vector of numbers with no missing value; `boundary.rds` is n by n,
   n being `length(pu_cells)`; each matrix file read is a `dgCMatrix`
   with n columns and the row names of its `layers` rows in `row` order.
   It reads one file at a time and skips a file with no layer in
   `names`, which is then not checked. `layers` defaults to
   `read_wtw_sparse_project(wtw_dir)`, and a table given is checked the
   same way.
5. **It returns `list(theme, weight, include, exclude, boundary,
   pu_cells)`**: each type a `dgCMatrix` of its kept layers, in the order
   of `layers`' files, then rows, and a 0-row `dgCMatrix` with n columns
   for a type with none, so a solve needs no special case.
6. **Left to the solving tool**: goal ranges (whether a goal is between 0
   and 1, or needed for a theme) and planning-unit area. They depend on
   how the tool solves, not on whether the project is well formed.
7. **No value rules**: values are returned as written; the writer has
   already applied step 05's rules.

## Consequences

- wtw-solve and any later tool read the project the same way, and the
  tests here pin what wtw-solve relies on (ADR 0029).
- A project that does not match its `layers.csv` stops with an error that
  names the file, rather than a solve on misaligned layers.
- A file skipped for `names` may be malformed without an error; it is
  checked when a layer in it is loaded.
- Peak memory is the kept rows, the largest file read and the boundary.
