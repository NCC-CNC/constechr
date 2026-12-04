#' Write a sparse Where To Work project from sparse layers and metadata
#'
#' Writes the final sparse inputs of a Where To Work (WTW) project, for
#' scripted WTW workflows (prioritizr, or wheretowork's `min_set_result()`
#' run from a script), from the sparse layers [extract_wtw_natdata_sparse()]
#' writes and the project's WTW metadata. It is the sparse format's step 05
#' of wtw-data-prep2 (ADR 0031): it applies step 05's rules to the layers,
#' takes names, goals and the other fields from the metadata, and writes
#' the matrices, layer and group tables, planning units and boundary matrix.
#' The layers, names, values, goals and metadata are those of the standard
#' WTW project for the same planning units; only the storage differs.
#'
#' @param project_dir The WTW project folder: a single folder path, holding
#'   `rij_dir`, under which `output_dir` is written. Missing output folders
#'   are created. Where the project lives is each tool's own setting.
#' @param metadata The project's WTW metadata, one row per layer, either:
#'   - a path to a CSV file, by default the project's
#'     `wtw/metadata/wtw-metadata.csv`, as wtw-data-prep2's step 04 writes it
#'     (the rows of [wtw_layer_metadata()]) and a user may have edited it; or
#'   - a data frame, such as [wtw_layer_metadata()] returns.
#'
#'   It needs the columns `Type`, `Theme`, `File`, `Name`, `Legend`,
#'   `Values`, `Color`, `Labels`, `Unit`, `Provenance`, `Visible`, `Hidden`,
#'   `Downloadable` and `Goal`; others are ignored. `File` names a layer's
#'   GeoTIFF in the standard format, the `metadata_file` of `rij_dir`'s
#'   `layers.csv`. `Type` must be one of `"theme"`, `"weight"`, `"include"`
#'   or `"exclude"`, and `Goal` a number or empty.
#' @param rij_dir The folder [extract_wtw_natdata_sparse()] wrote, as a path
#'   relative to `project_dir`. The default, `"rij"`, is its default.
#' @param output_dir The folder the sparse inputs are written to, as a path
#'   relative to `project_dir`, other than `rij_dir`. The default, `"wtw"`, is
#'   the project's WTW folder, where the standard format writes its files.
#' @param goal_decimals The decimal places each layer's goal is rounded to
#'   ([round()]): a single whole number of 0 or more, or `NULL` or `Inf` to
#'   keep the metadata's full precision. The default, 7, gives the goals the
#'   standard project's `-configs.yaml` holds, as `yaml::write_yaml()`
#'   writes them, which are the goals the WTW app solves with (ADR 0034).
#' @param overwrite A single logical: `TRUE` (the default) replaces existing
#'   files; `FALSE` stops with an error, before anything is written, if a
#'   file to write exists.
#'
#' @section Method:
#' 1. **Inputs**: `rij_dir`'s `layers.csv` (its `group`, `file`, `row`,
#'    `name`, `metadata_file`, `subdir` and `datatype` columns),
#'    `dropped_layers.csv`, `planning_units.tif`, `pu_cells.rds` and group
#'    matrices, as [extract_wtw_natdata_sparse()] writes them. A metadata
#'    file is read as wtw-data-prep2's step 05 reads it with
#'    `readr::read_csv()`: every column as text, empty fields and `NA` as
#'    missing, and spaces around unquoted fields trimmed. Its encoding is
#'    guessed: UTF-8 (with or without a byte order mark) if its bytes are
#'    valid UTF-8, otherwise Windows-1252. A data frame's columns are
#'    turned into text with [as.character()], and empty strings are
#'    missing.
#' 2. **Checks**, step 05's checks 1 to 3, before anything is read or
#'    written; each error names the rows: metadata rows whose `File` is not
#'    a layer of `layers.csv` (1); layers with no metadata row (2); a `Type`
#'    other than `"theme"`, `"weight"`, `"include"` or `"exclude"` (3).
#'    Also an error: two metadata rows with the same `File`, a `Goal` that
#'    is not a number, and two layers with the same name after the theme
#'    rename; and a `goal_decimals` that is not a whole number of 0 or
#'    more, `NULL` or `Inf`. Step 05's check 4, manual legends against
#'    each layer's values, is left to the caller, which has
#'    `layers.csv`'s `values` and `n_values` columns for it.
#' 3. **Step 05's rules**, in step 05's order, for each layer:
#'    1. a layer whose values sum to 0 (stored `NA` values ignored) is
#'       dropped, with a warning naming its `File`; step 05 tests the sum,
#'       not whether any value is non-zero. A layer holding both `Inf` and
#'       `-Inf` is kept, as step 05's `terra::global(na.rm = TRUE)` sum is
#'       not 0 for it;
#'    2. themes: `.` becomes `_` in the layer's name;
#'    3. weights: values below 0 become 0 (`terra::clamp(lower = 0)`);
#'    4. includes and excludes: values at or below 0.5 become 0 and values
#'       above 0.5 become 1, as `terra::classify()` with the intervals
#'       `(-Inf, 0.5]` and `(0.5, Inf]` gives them (closed on the right;
#'       `-Inf` and `NA` are left as they are).
#'
#'    Rules 2 to 4 follow the metadata's `Type`, not the catalogue's. Stored
#'    zeros are then dropped ([Matrix::drop0()]). A layer emptied by rules 3
#'    and 4 is kept, as the standard project keeps it.
#' 4. **Groups**: each group matrix of `rij_dir` is read whole, one at a
#'    time, and written to the same relative path in `output_dir` with its
#'    layers in metadata order and the dropped layers removed. A group with
#'    no layer left is not written. Groups are in `layers.csv`'s order.
#' 5. **Planning units**: `planning_units.tif` and `pu_cells.rds` are copied
#'    from `rij_dir`; planning unit `j` is column `j` of every matrix.
#' 6. **Boundary**, as wheretowork's `Dataset` builds it for the standard
#'    project: for a lat/long `planning_units.tif`,
#'    [geodesic_boundary_matrix()], in metres; otherwise
#'    [prioritizr::boundary_matrix()] on it (raster cells, edges and
#'    perimeters from the cell size, in CRS units), multiplied by the CRS's
#'    linear unit in metres (`terra::linearUnits()`, GDAL's factor; 1 when
#'    the raster has no CRS). Then its rows and columns are subset to the
#'    planning units, in planning-unit order. Nationally that is about 22
#'    million neighbour pairs.
#' 7. **Goals**: each layer's `Goal` is rounded to `goal_decimals` decimal
#'    places with [round()], in `layers.csv` and the returned table. With
#'    the default, 7, they equal the goals of the standard project's
#'    `-configs.yaml`, which `yaml::write_yaml()` writes with 7 decimal
#'    places, for goals from 1e-4 to 1. They differ only for a goal exactly
#'    halfway at the 8th decimal place, and for goals below 1e-4, which
#'    yaml writes in scientific notation. With `NULL` or `Inf` the goals
#'    keep the metadata's full precision. The metadata is not changed.
#' 8. **Statistics** in `layers.csv` come from [rij_layer_stats()] on the
#'    final matrices.
#'
#' The other fields of each layer come from the metadata, so edits to
#' `wtw-metadata.csv` (goals, names, legends) carry through, as they do in
#' the standard format. Memory: one group matrix at a time, about two to
#' three times its size while the rules are applied; the matrices are never
#' made dense. Decisions are recorded in ADR 0031, ADR 0033 and ADR 0034.
#'
#' @section Files written:
#' In `<project_dir>/<output_dir>/`:
#' - the group matrices, `species/<stem>.rds` and `<type>_<folder>.rds`:
#'   `Matrix::dgCMatrix`, layers by planning units, with the layers' names
#'   as row names, no column names and no stored zeros;
#' - `groups.csv`: one row per matrix, with `group`, `file` (relative to
#'   `output_dir`), `type` (its layers' types, separated by `;` if more than
#'   one), `source` (its layers' NAT_DATA folders, the `subdir` of
#'   `layers.csv`, separated by `;`), `n_layers`, `nnz` (stored values) and
#'   `presence_only` (`TRUE` if it stores values and all are 1);
#' - `layers.csv`: one row per layer, as returned (see Value);
#' - `dropped_layers.csv`: `group`, `name` and `reason`: the rows of
#'   `rij_dir`'s, then the layers dropped by rule 1, with the reason `"no
#'   values after conversion to <datatype>"` (a layer with no non-zero
#'   value) or `"values sum to 0"`;
#' - `planning_units.tif` and `pu_cells.rds`, copied from `rij_dir`;
#' - `boundary.rds`: a `Matrix::dsCMatrix`, planning units by planning units,
#'   in metres; off the diagonal the length of the edge two planning units
#'   share, on it each planning unit's perimeter;
#' - `format_version.txt`: `1`, the sparse layout's version.
#'
#' The CSV files are written with [utils::write.csv()] (`row.names =
#' FALSE`), missing values as empty fields and doubles with the fewest
#' significant digits (15 to 17) that read back identical, as
#' [extract_wtw_natdata_sparse()] writes them. Other files in `output_dir`,
#' such as the standard format's, are left as they are, including group
#' matrices of an earlier run that this one does not write; `groups.csv`
#' lists the matrices.
#'
#' @return The layer table, invisibly: a data frame with one row per layer
#'   of the matrices written, by group and row, and the columns `group`,
#'   `file` (the matrix file, relative to `output_dir`), `row` (the layer's
#'   row in it), `name` (its row name); the metadata's fields, lower-cased:
#'   `type`, `theme`, `title` (`Name`), `legend`, `values`, `color`,
#'   `labels`, `unit`, `provenance`, `visible`, `hidden`, `downloadable`
#'   (text, `NA` where missing), `goal` (a number rounded to
#'   `goal_decimals` decimal places, `NA` where missing) and
#'   `metadata_file` (`File`); then statistics of the final values over the
#'   planning units, from [rij_layer_stats()]: `n_pu` (planning units with
#'   a non-zero value), `total`, `min_nonzero`, `max` and `n_values`
#'   (distinct values, zeros included).
#'
#' @family wtw
#' @seealso [extract_wtw_natdata_sparse()], which writes `rij_dir`;
#'   [wtw_layer_metadata()] for the metadata; [geodesic_boundary_matrix()]
#'   and [rij_layer_stats()], which it calls.
#' @export
#'
#' @examples
#' # A small NAT_DATA-like folder (see extract_wtw_natdata_sparse()): the
#' # species and the weight layers, for an AOI
#' natdata_dir <- system.file("extdata", "natdata", package = "constechr")
#' catalogue <- read_natdata_metadata(natdata_dir, active_only = FALSE)
#' layers <- read_natdata_metadata(natdata_dir)
#' keep <- layers$type == "weight" | layers$file_name == "features.rds"
#' layers <- layers[keep, ]
#' project_dir <- file.path(tempdir(), "wtw_sparse_project")
#' aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")
#'
#' if (requireNamespace("prioritizr", quietly = TRUE) &&
#'   requireNamespace("readxl", quietly = TRUE)) {
#'   # Steps 02 and 03: planning units and sparse layers
#'   pu <- create_wtw_planning_units(aoi, natdata_dir, project_dir)
#'   rij <- extract_wtw_natdata_sparse(
#'     natdata_dir, project_dir,
#'     layers = layers, progress = NULL
#'   )
#'
#'   # Step 04: the metadata, from the layers' statistics
#'   metadata <- wtw_layer_metadata(
#'     data.frame(
#'       file = rij$metadata_file, subdir = rij$subdir,
#'       n_values = rij$n_values, max = rij$max, product_id = rij$product_id
#'     ),
#'     catalogue, read_natdata_species_metadata(natdata_dir)
#'   )
#'   metadata_file <- file.path(project_dir, "wtw-metadata.csv")
#'   utils::write.csv(metadata, metadata_file, row.names = FALSE)
#'
#'   # Step 05: the sparse project
#'   x <- write_wtw_sparse_project(project_dir, metadata_file)
#'   x[, c("group", "name", "type", "title", "goal", "n_pu", "max")]
#'   list.files(file.path(project_dir, "wtw"), recursive = TRUE)
#'   read.csv(file.path(project_dir, "wtw", "groups.csv"))
#'
#'   # Planning units by planning units, in metres
#'   bm <- readRDS(file.path(project_dir, "wtw", "boundary.rds"))
#'   bm[1:3, 1:3]
#' }
write_wtw_sparse_project <- function(project_dir,
                                     metadata = file.path(
                                       project_dir, "wtw", "metadata",
                                       "wtw-metadata.csv"
                                     ),
                                     rij_dir = "rij", output_dir = "wtw",
                                     goal_decimals = 7, overwrite = TRUE) {
  call <- environment()
  check_project_dir(project_dir, call, null_ok = FALSE)
  check_project_file(rij_dir, "rij_dir", call, folder = TRUE)
  check_project_file(output_dir, "output_dir", call, folder = TRUE)
  check_distinct_files(list(rij_dir = rij_dir, output_dir = output_dir), call)
  check_goal_decimals(goal_decimals, call)
  check_flag(overwrite, "overwrite", call)

  in_dir <- file.path(project_dir, rij_dir)
  layers <- read_sparse_rij_dir(in_dir, call)
  meta <- read_wtw_metadata(metadata, call)
  plan <- sparse_project_plan(layers, meta, goal_decimals, call)

  out_dir <- file.path(project_dir, output_dir)
  fixed <- c(
    "planning_units.tif", "pu_cells.rds", "boundary.rds", "groups.csv",
    "layers.csv", "dropped_layers.csv", "format_version.txt"
  )
  outputs <- file.path(out_dir, c(fixed, unique(plan$file)))
  inputs <- file.path(
    in_dir,
    c(
      "planning_units.tif", "pu_cells.rds", "layers.csv",
      "dropped_layers.csv", unique(plan$file)
    )
  )
  is_input <- outputs[path_key(outputs) %in% path_key(inputs)]
  if (length(is_input) > 0) {
    cli::cli_abort(
      c(
        "The output files must not be input files.",
        "x" = "Input file{?s}: {.file {is_input}}.",
        "i" = "Use another {.arg output_dir}."
      ),
      call = call
    )
  }
  if (!overwrite) {
    check_no_existing_files(outputs, call)
  }
  pu_cells <- readRDS(file.path(in_dir, "pu_cells.rds"))

  create_dir(out_dir)
  tables <- list()
  groups <- list()
  dropped <- list()
  for (file in unique(plan$file)) {
    part <- plan[plan$file == file, , drop = FALSE]
    x <- sparse_project_group(part, in_dir, out_dir, length(pu_cells), call)
    if (!is.null(x$table)) {
      tables[[length(tables) + 1]] <- x$table
      groups[[length(groups) + 1]] <- x$group
    }
    if (!is.null(x$dropped)) {
      dropped[[length(dropped) + 1]] <- x$dropped
    }
    rm(x)
    gc()
  }
  dropped <- do.call(rbind, dropped)
  if (!is.null(dropped)) {
    cli::cli_warn(
      c(
        "Dropped {nrow(dropped)} layer{?s} whose values sum to 0 in the
        planning units.",
        "i" = "{.file {dropped$metadata_file}}"
      ),
      call = call
    )
  }

  file.copy(
    file.path(in_dir, c("planning_units.tif", "pu_cells.rds")), out_dir,
    overwrite = TRUE, copy.date = TRUE
  )
  pu <- terra::rast(file.path(out_dir, "planning_units.tif"))
  saveRDS(
    sparse_boundary_matrix(pu, length(pu_cells), call),
    file.path(out_dir, "boundary.rds")
  )

  table <- sparse_project_table(tables)
  write_sparse_csv(table, file.path(out_dir, "layers.csv"))
  write_sparse_csv(
    sparse_project_groups(groups), file.path(out_dir, "groups.csv")
  )
  previous <- utils::read.csv(
    file.path(in_dir, "dropped_layers.csv"),
    colClasses = "character", na.strings = "", check.names = FALSE
  )
  previous <- previous[intersect(c("group", "name", "reason"), names(previous))]
  previous <- rbind(
    data.frame(group = character(), name = character(), reason = character()),
    previous
  )
  if (!is.null(dropped)) {
    previous <- rbind(previous, dropped[c("group", "name", "reason")])
  }
  write_sparse_csv(previous, file.path(out_dir, "dropped_layers.csv"))
  writeLines("1", file.path(out_dir, "format_version.txt"))
  invisible(table)
}

#' Read the layer table of a sparse step 03 folder
#'
#' @param in_dir The folder `extract_wtw_natdata_sparse()` wrote.
#' @param call The environment that errors name.
#' @return Its `layers.csv` as a data frame of text columns, `row` an
#'   integer; an error if a file of the folder is missing or `layers.csv`
#'   lacks a column used.
#' @noRd
read_sparse_rij_dir <- function(in_dir, call) {
  needed <- file.path(
    in_dir,
    c("layers.csv", "dropped_layers.csv", "planning_units.tif", "pu_cells.rds")
  )
  missing <- needed[!file.exists(needed)]
  if (length(missing) > 0) {
    cli::cli_abort(
      c(
        "{.arg rij_dir} must hold the files {.fn extract_wtw_natdata_sparse}
        writes.",
        "x" = "Missing: {.file {missing}}.",
        "i" = "Run {.fn extract_wtw_natdata_sparse} first, or give its folder
        as {.arg rij_dir}."
      ),
      call = call
    )
  }
  path <- needed[1]
  layers <- utils::read.csv(
    path,
    colClasses = "character", na.strings = "", check.names = FALSE
  )
  columns <- c(
    "group", "file", "row", "name", "metadata_file", "subdir", "datatype"
  )
  absent <- setdiff(columns, names(layers))
  if (length(absent) > 0) {
    cli::cli_abort(
      c(
        "{.file {path}} must have the columns
        {.fn extract_wtw_natdata_sparse} writes.",
        "x" = "Missing column{?s}: {.field {absent}}."
      ),
      call = call
    )
  }
  layers <- layers[columns]
  layers$row <- as.integer(layers$row)
  layers
}

#' Read a project's WTW metadata as wtw-data-prep2's step 05 reads it
#'
#' @param metadata A path to a CSV file, or a data frame.
#' @param call The environment that errors name.
#' @return A data frame of text columns (`NA` where missing) with the
#'   metadata's columns, in the order of `metadata_columns()`; an error if
#'   `metadata` is neither, the file does not exist, or a column is
#'   missing.
#' @noRd
read_wtw_metadata <- function(metadata, call) {
  if (is.data.frame(metadata)) {
    x <- as.data.frame(lapply(metadata, function(v) {
      v <- as.character(v)
      v[!is.na(v) & !nzchar(v)] <- NA
      v
    }), stringsAsFactors = FALSE, optional = TRUE)
    names(x) <- names(metadata)
    what <- "{.arg metadata}"
  } else {
    if (!assertthat::is.string(metadata) || is.na(metadata)) {
      cli::cli_abort(
        "{.arg metadata} must be a path to a CSV file or a data frame, not
        {.obj_type_friendly {metadata}}.",
        call = call
      )
    }
    if (!file.exists(metadata) || dir.exists(metadata)) {
      cli::cli_abort(
        c(
          "{.arg metadata} must be an existing file; {.file {metadata}} does
          not exist.",
          "i" = "Write the project's WTW metadata first, as rows of
          {.fn wtw_layer_metadata}."
        ),
        call = call
      )
    }
    x <- utils::read.csv(
      metadata,
      fileEncoding = guess_csv_encoding(metadata), colClasses = "character",
      na.strings = c("", "NA"), check.names = FALSE, strip.white = TRUE
    )
    x[] <- lapply(x, enc2utf8)
    what <- "{.file {metadata}}"
  }
  columns <- metadata_columns()
  absent <- setdiff(columns, names(x))
  if (length(absent) > 0) {
    cli::cli_abort(
      c(
        paste(what, "must have the columns of {.fn wtw_layer_metadata}."),
        "x" = "Missing column{?s}: {.field {absent}}."
      ),
      call = call
    )
  }
  x <- x[columns]
  rownames(x) <- NULL
  x
}

#' The columns of a WTW metadata file
#'
#' @return The column names, in the order `wtw_layer_metadata()` returns
#'   them.
#' @noRd
metadata_columns <- function() {
  c(
    "Type", "Theme", "File", "Name", "Legend", "Values", "Color", "Labels",
    "Unit", "Provenance", "Visible", "Hidden", "Downloadable", "Goal"
  )
}

#' Guess a CSV file's encoding
#'
#' @param path A file path.
#' @return `"UTF-8-BOM"` for UTF-8 with a byte order mark, `"UTF-8"` for
#'   bytes that are valid UTF-8 (ASCII included), otherwise `"CP1252"`
#'   (Windows-1252, which Excel writes on Windows).
#' @noRd
guess_csv_encoding <- function(path) {
  bytes <- readBin(path, "raw", file.size(path))
  bom <- as.raw(c(0xef, 0xbb, 0xbf))
  if (length(bytes) >= 3 && identical(bytes[1:3], bom)) {
    return("UTF-8-BOM")
  }
  bytes <- bytes[bytes != as.raw(0)]
  if (validUTF8(rawToChar(bytes))) "UTF-8" else "CP1252"
}

#' Check the goal_decimals argument
#'
#' @param x The value given.
#' @param call The environment that errors name.
#' @return `x`, invisibly; an error if it is not `NULL`, `Inf` or a single
#'   whole number of 0 or more.
#' @noRd
check_goal_decimals <- function(x, call) {
  whole <- assertthat::is.number(x) && !is.na(x) && x >= 0 &&
    (is.infinite(x) || x == round(x))
  ok <- is.null(x) || whole
  if (!ok) {
    given <- if (assertthat::is.number(x)) {
      "{.val {x}}"
    } else {
      "{.obj_type_friendly {x}}"
    }
    cli::cli_abort(
      paste0(
        "{.arg goal_decimals} must be a whole number of 0 or more, ",
        "{.code NULL} or {.code Inf}, not ", given, "."
      ),
      call = call
    )
  }
  invisible(x)
}

#' Join the sparse layers to their metadata, checked, in output order
#'
#' @param layers The table from `read_sparse_rij_dir()`.
#' @param meta The table from `read_wtw_metadata()`.
#' @param goal_decimals The decimal places goals are rounded to, or `NULL`
#'   or `Inf` for full precision.
#' @param call The environment that errors name.
#' @return `layers` with each layer's metadata row (`meta_row`), the
#'   metadata's columns, `goal` (rounded to `goal_decimals`) and `out_name`
#'   (the name after the theme rename),
#'   ordered by group (in `layers`' order) and then by metadata row; an
#'   error for step 05's checks 1 to 3 and the other checks of
#'   `write_wtw_sparse_project()`'s Method.
#' @noRd
sparse_project_plan <- function(layers, meta, goal_decimals, call) {
  rows <- function(i) {
    paste0(
      "Row ", i, ": ", meta$File[i], " (Name: ", meta$Name[i], ", Type: ",
      meta$Type[i], ")"
    )
  }
  is_repeated <- meta$File %in% meta$File[duplicated(meta$File)]
  repeated <- which(!is.na(meta$File) & is_repeated)
  if (length(repeated) > 0) {
    cli::cli_abort(
      c(
        "{.arg metadata} must have one row per layer, but rows repeat a
        {.field File}:",
        stats::setNames(rows(repeated), rep("x", length(repeated)))
      ),
      call = call
    )
  }
  missing <- which(!meta$File %in% layers$metadata_file)
  if (length(missing) > 0) {
    cli::cli_abort(
      c(
        "Check 1: {cli::qty(length(missing))} {?a row/rows} of
        {.arg metadata} {?names a file that is not a layer/name files that
        are not layers} of {.arg rij_dir}'s {.file layers.csv}:",
        stats::setNames(rows(missing), rep("x", length(missing)))
      ),
      call = call
    )
  }
  unlisted <- layers$metadata_file[!layers$metadata_file %in% meta$File]
  if (length(unlisted) > 0) {
    cli::cli_abort(
      c(
        "Check 2: {cli::qty(length(unlisted))} {?a layer/layers} of
        {.arg rij_dir}'s {.file layers.csv} {?has/have} no row in
        {.arg metadata}:",
        stats::setNames(unlisted, rep("x", length(unlisted)))
      ),
      call = call
    )
  }
  types <- c("theme", "include", "weight", "exclude")
  invalid <- which(is.na(meta$Type) | !meta$Type %in% types)
  if (length(invalid) > 0) {
    cli::cli_abort(
      c(
        "Check 3: {.field Type} must be one of {.or {.str {types}}}.",
        stats::setNames(rows(invalid), rep("x", length(invalid)))
      ),
      call = call
    )
  }
  goal <- suppressWarnings(as.numeric(meta$Goal))
  bad <- which(!is.na(meta$Goal) & is.na(goal))
  if (length(bad) > 0) {
    cli::cli_abort(
      c(
        "{.field Goal} must be a number or empty.",
        stats::setNames(
          paste0(rows(bad), ": Goal '", meta$Goal[bad], "'"),
          rep("x", length(bad))
        )
      ),
      call = call
    )
  }

  k <- match(layers$metadata_file, meta$File)
  plan <- cbind(layers, meta_row = k, meta[k, ], stringsAsFactors = FALSE)
  plan$goal <- goal[k]
  if (!is.null(goal_decimals) && is.finite(goal_decimals)) {
    plan$goal <- round(plan$goal, goal_decimals)
  }
  plan$out_name <- ifelse(
    plan$Type == "theme", gsub(".", "_", plan$name, fixed = TRUE), plan$name
  )
  repeated <- unique(plan$out_name[duplicated(plan$out_name)])
  if (length(repeated) > 0) {
    cli::cli_abort(
      c(
        "Layer names must be unique, but renaming themes (replacing
        {.code .} with {.code _}) repeats {.str {repeated}}.",
        "i" = "Rename the layers in NAT_DATA, or change the {.field Type} of
        one of them in {.arg metadata}."
      ),
      call = call
    )
  }
  group_order <- match(plan$file, unique(plan$file))
  plan <- plan[order(group_order, plan$meta_row), , drop = FALSE]
  rownames(plan) <- NULL
  plan
}

#' Apply step 05's rules to one group and write its matrix
#'
#' @param part The group's rows of the table from `sparse_project_plan()`,
#'   in output order.
#' @param in_dir,out_dir The input and output folders.
#' @param n_pu The number of planning units.
#' @param call The environment that errors name.
#' @return A list: `table`, the group's rows of the layer table before
#'   `sparse_project_table()` (`NULL` if no layer is left); `group`, its row
#'   of `groups.csv`; `dropped`, the layers dropped by rule 1 (`group`,
#'   `name`, `reason`, `metadata_file`) or `NULL`.
#' @noRd
sparse_project_group <- function(part, in_dir, out_dir, n_pu, call) {
  file <- part$file[1]
  path <- file.path(in_dir, file)
  if (!file.exists(path)) {
    cli::cli_abort(
      "The group matrix {.file {path}} that {.file layers.csv} lists does not
      exist.",
      call = call
    )
  }
  rij <- readRDS(path)
  ok <- inherits(rij, "dgCMatrix") && ncol(rij) == n_pu &&
    all(part$row >= 1 & part$row <= nrow(rij)) &&
    identical(rownames(rij)[part$row], part$name)
  if (!ok) {
    cli::cli_abort(
      c(
        "The group matrix {.file {path}} does not match {.file layers.csv}
        and {.file pu_cells.rds}.",
        "i" = "It must be a {.cls dgCMatrix} with one column per planning
        unit and the rows {.file layers.csv} names. Run
        {.fn extract_wtw_natdata_sparse} again."
      ),
      call = call
    )
  }
  # Rule 1: drop layers whose values sum to 0. A sum of NaN (Inf and -Inf)
  # keeps the layer: step 05's terra::global(na.rm = TRUE) sum is not 0 then
  sums <- Matrix::rowSums(rij, na.rm = TRUE)[part$row]
  zero <- !is.na(sums) & sums == 0
  dropped <- NULL
  if (any(zero)) {
    counts <- rij_row_counts(rij, nonzero = TRUE)[part$row[zero]]
    reason <- ifelse(
      counts == 0,
      ifelse(
        is.na(part$datatype[zero]), "no values after conversion",
        paste("no values after conversion to", part$datatype[zero])
      ),
      "values sum to 0"
    )
    dropped <- data.frame(
      group = part$group[zero], name = part$name[zero], reason = reason,
      metadata_file = part$metadata_file[zero], stringsAsFactors = FALSE
    )
  }
  part <- part[!zero, , drop = FALSE]
  if (nrow(part) == 0) {
    return(list(table = NULL, group = NULL, dropped = dropped))
  }
  if (!identical(part$row, seq_len(nrow(rij)))) {
    rij <- rij[part$row, , drop = FALSE]
  }

  # Rules 3 and 4, on the stored values by their row's type
  rij <- sparse_apply_rule(rij, part$Type == "weight", function(v) {
    ifelse(!is.na(v) & v < 0, 0, v)
  })
  rij <- sparse_apply_rule(
    rij, part$Type %in% c("include", "exclude"), function(v) {
      v[!is.na(v) & v > 0.5] <- 1
      v[!is.na(v) & v > -Inf & v <= 0.5] <- 0
      v
    }
  )
  rij <- Matrix::drop0(rij)
  # Rule 2: rename themes
  rownames(rij) <- part$out_name

  out <- file.path(out_dir, file)
  create_dir(dirname(out))
  saveRDS(rij, out)
  stats <- rij_layer_stats(rij, max_values = 0)
  x <- rij@x
  group <- data.frame(
    group = part$group[1], file = file,
    type = paste(unique(part$Type), collapse = ";"),
    source = paste(unique(stats::na.omit(part$subdir)), collapse = ";"),
    n_layers = nrow(rij), nnz = length(x),
    presence_only = length(x) > 0 && isTRUE(min(x) == 1 && max(x) == 1),
    stringsAsFactors = FALSE
  )
  table <- data.frame(
    group = part$group, file = file, row = seq_len(nrow(rij)),
    name = part$out_name, type = part$Type, theme = part$Theme,
    title = part$Name, legend = part$Legend, values = part$Values,
    color = part$Color, labels = part$Labels, unit = part$Unit,
    provenance = part$Provenance, visible = part$Visible,
    hidden = part$Hidden, downloadable = part$Downloadable,
    goal = part$goal, metadata_file = part$metadata_file,
    n_pu = stats$n_nonzero, total = stats$total,
    min_nonzero = stats$min_nonzero, max = stats$max,
    n_values = stats$n_values, stringsAsFactors = FALSE
  )
  list(table = table, group = group, dropped = dropped)
}

#' Apply one of step 05's value rules to some rows of a matrix
#'
#' A group's rows are usually all of one type, so the stored values are
#' indexed by row only when some rows but not all take the rule: no vector
#' as long as the stored values is made for a group whose rows all take it,
#' or none do.
#'
#' @param rij A `dgCMatrix`.
#' @param rows A logical vector, one per row of `rij`: the rows that take
#'   the rule.
#' @param rule A function of a double vector of stored values, returning
#'   their new values.
#' @return `rij` with `rule` applied to the stored values of `rows`.
#' @noRd
sparse_apply_rule <- function(rij, rows, rule) {
  if (!any(rows)) {
    return(rij)
  }
  if (all(rows)) {
    rij@x <- rule(rij@x)
    return(rij)
  }
  k <- rows[rij@i + 1L]
  rij@x[k] <- rule(rij@x[k])
  rij
}

#' The layer table of a sparse project
#'
#' @param tables The groups' tables from `sparse_project_group()`.
#' @return One data frame (with no rows but the columns when `tables` is
#'   empty), row names 1 to n.
#' @noRd
sparse_project_table <- function(tables) {
  if (length(tables) == 0) {
    chr <- character()
    num <- numeric()
    return(data.frame(
      group = chr, file = chr, row = integer(), name = chr, type = chr,
      theme = chr, title = chr, legend = chr, values = chr, color = chr,
      labels = chr, unit = chr, provenance = chr, visible = chr,
      hidden = chr, downloadable = chr, goal = num, metadata_file = chr,
      n_pu = integer(), total = num, min_nonzero = num, max = num,
      n_values = integer(), stringsAsFactors = FALSE
    ))
  }
  out <- do.call(rbind, tables)
  rownames(out) <- NULL
  out
}

#' The group table of a sparse project
#'
#' @param groups The groups' rows from `sparse_project_group()`.
#' @return One data frame (with no rows but the columns when `groups` is
#'   empty).
#' @noRd
sparse_project_groups <- function(groups) {
  out <- do.call(rbind, c(
    list(data.frame(
      group = character(), file = character(), type = character(),
      source = character(), n_layers = integer(), nnz = integer(),
      presence_only = logical(), stringsAsFactors = FALSE
    )),
    groups
  ))
  rownames(out) <- NULL
  out
}

#' The boundary matrix of a sparse project's planning units, in metres
#'
#' @param pu The planning-unit raster: ids 1 to `n_pu`, `NA` elsewhere.
#' @param n_pu The number of planning units.
#' @param call The environment that errors name.
#' @return A `dsCMatrix`, `n_pu` by `n_pu`, in planning-unit order; an error
#'   if `pu` does not hold the ids 1 to `n_pu`.
#' @noRd
sparse_boundary_matrix <- function(pu, n_pu, call) {
  v <- terra::values(pu, mat = FALSE)
  cells <- which(!is.na(v))
  ids <- v[cells]
  rm(v)
  cells <- cells[order(ids)]
  if (!identical(as.numeric(sort(ids)), as.numeric(seq_len(n_pu)))) {
    cli::cli_abort(
      c(
        "{.file planning_units.tif} must hold the planning-unit ids 1 to
        {n_pu}, one per planning unit of {.file pu_cells.rds}.",
        "i" = "Run {.fn extract_wtw_natdata_sparse} again."
      ),
      call = call
    )
  }
  rm(ids)
  if (terra::is.lonlat(pu)) {
    bm <- geodesic_boundary_matrix(pu)
  } else {
    check_prioritizr(call)
    bm <- prioritizr::boundary_matrix(pu)
    factor <- crs_metres(pu)
    if (factor != 1) {
      bm <- bm * factor
    }
  }
  bm <- bm[cells, cells]
  if (!inherits(bm, "dsCMatrix")) {
    bm <- Matrix::forceSymmetric(bm)
  }
  bm
}

#' The length of a raster CRS's linear unit in metres
#'
#' @param x A `SpatRaster`, not lat/long.
#' @return `terra::linearUnits(x)`, or 1 when `x` has no CRS or GDAL gives
#'   no factor, as wheretowork leaves the boundary in CRS units then.
#' @noRd
crs_metres <- function(x) {
  if (!nzchar(terra::crs(x))) {
    return(1)
  }
  factor <- terra::linearUnits(x)
  if (!is.finite(factor) || factor <= 0) 1 else factor
}
