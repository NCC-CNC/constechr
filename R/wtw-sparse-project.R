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
#' Each layer's type, theme and goal come from the metadata, so edits to
#' `wtw-metadata.csv` carry through, as they do in the standard format. Its
#' display fields (`Name`, legends, colours and the rest) are not copied
#' into `layers.csv`: a scripted solve does not use them, and they are one
#' join away on `metadata_file` (ADR 0036). Memory: one group matrix at a
#' time, about two to three times its size while the rules are applied;
#' the matrices are never made dense. Decisions are recorded in ADR 0031
#' and ADRs 0033 to 0036.
#'
#' @section Files written:
#' In `<project_dir>/<output_dir>/`:
#' - the group matrices, `species/<stem>.rds` and `<type>_<folder>.rds`:
#'   `Matrix::dgCMatrix`, layers by planning units, with the layers' names
#'   as row names, no column names and no stored zeros;
#' - `layers.csv`: one row per layer, as returned (see Value); its `file`
#'   column lists the matrices;
#' - `dropped_layers.csv`: `group`, `name` and `reason`: the rows of
#'   `rij_dir`'s, then the layers dropped by rule 1, with the reason `"no
#'   values after conversion to <datatype>"` (a layer with no non-zero
#'   value) or `"values sum to 0"`;
#' - `planning_units.tif` and `pu_cells.rds`, copied from `rij_dir`;
#' - `boundary.rds`: a `Matrix::dsCMatrix`, planning units by planning units,
#'   in metres; off the diagonal the length of the edge two planning units
#'   share, on it each planning unit's perimeter.
#'
#' The CSV files are written with [utils::write.csv()] (`row.names =
#' FALSE`), missing values as empty fields and doubles with the fewest
#' significant digits (15 to 17) that read back identical, as
#' [extract_wtw_natdata_sparse()] writes them. Other files in `output_dir`,
#' such as the standard format's, are left as they are, including group
#' matrices of an earlier run that this one does not write; `layers.csv`
#' lists the current matrices.
#'
#' @return The layer table, invisibly: a data frame with one row per layer
#'   of the matrices written, by group and row, and the columns `group`,
#'   `file` (the matrix file, relative to `output_dir`), `row` (the layer's
#'   row in it), `name` (its row name); from the metadata, lower-cased:
#'   `type`, `theme` (text, `NA` where missing), `goal` (a number rounded
#'   to `goal_decimals` decimal places, `NA` where missing) and
#'   `metadata_file` (`File`, the join to the metadata); then statistics
#'   of the final values over the planning units, from
#'   [rij_layer_stats()]: `n_pu` (planning units with a non-zero value),
#'   `total`, `min_nonzero`, `max` and `n_values` (distinct values, zeros
#'   included).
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
#'   x[, c("group", "name", "type", "goal", "n_pu", "total")]
#'   list.files(file.path(project_dir, "wtw"), recursive = TRUE)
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
    "planning_units.tif", "pu_cells.rds", "boundary.rds", "layers.csv",
    "dropped_layers.csv"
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
  dropped <- list()
  for (file in unique(plan$file)) {
    part <- plan[plan$file == file, , drop = FALSE]
    x <- sparse_project_group(part, in_dir, out_dir, length(pu_cells), call)
    if (!is.null(x$table)) {
      tables[[length(tables) + 1]] <- x$table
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
#'   `sparse_project_table()` (`NULL` if no layer is left); `dropped`, the
#'   layers dropped by rule 1 (`group`, `name`, `reason`, `metadata_file`)
#'   or `NULL`.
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
    return(list(table = NULL, dropped = dropped))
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
  table <- data.frame(
    group = part$group, file = file, row = seq_len(nrow(rij)),
    name = part$out_name, type = part$Type, theme = part$Theme,
    goal = part$goal, metadata_file = part$metadata_file,
    n_pu = stats$n_nonzero, total = stats$total,
    min_nonzero = stats$min_nonzero, max = stats$max,
    n_values = stats$n_values, stringsAsFactors = FALSE
  )
  list(table = table, dropped = dropped)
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
      theme = chr, goal = num, metadata_file = chr,
      n_pu = integer(), total = num, min_nonzero = num, max = num,
      n_values = integer(), stringsAsFactors = FALSE
    ))
  }
  out <- do.call(rbind, tables)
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

#' Read and check the layer table of a sparse Where To Work project
#'
#' Reads `layers.csv` of a sparse Where To Work (WTW) project, as
#' [write_wtw_sparse_project()] writes it, and checks that the project is
#' complete and its table consistent, before a scripted solve loads the
#' matrices with [load_wtw_sparse_matrices()]. It reads no matrix.
#'
#' @param wtw_dir The sparse project folder: a single folder path, the
#'   `<project_dir>/<output_dir>` of [write_wtw_sparse_project()], by
#'   default `<project_dir>/wtw`. Where the project lives is each tool's own
#'   setting.
#'
#' @section Method:
#' 1. **Files**: `wtw_dir` must hold `layers.csv`, `boundary.rds`,
#'    `planning_units.tif` and `pu_cells.rds`.
#' 2. **Reading**: `layers.csv` is read with [utils::read.csv()], every
#'    column as text and empty fields as missing, then typed as
#'    [write_wtw_sparse_project()] returns its table: `row`, `n_pu` and
#'    `n_values` as integers; `goal`, `total`, `min_nonzero` and `max` as
#'    doubles, read back exactly as written (ADR 0032); the other columns
#'    as text. Columns other than these are kept as text.
#' 3. **Checks**, each error naming the rows or values at fault:
#'    `layers.csv` has the columns `file`, `row`, `name`, `type`, `theme`
#'    and `goal`; every file in `unique(file)` exists in `wtw_dir`; each
#'    file's `row` values are 1 to n, once each; names are given and
#'    unique; `type` is `"theme"`, `"weight"`, `"include"` or `"exclude"`;
#'    and `row`, `goal` and the statistics columns hold numbers (`row` whole
#'    numbers).
#'
#' Goals are not range-checked, and planning-unit area is not computed:
#' both are the solving tool's (ADR 0037). Matrix contents are checked by
#' [load_wtw_sparse_matrices()] as it reads them.
#'
#' @return `layers.csv` as a data frame, typed as the table
#'   [write_wtw_sparse_project()] returns (see its Value), with row names 1
#'   to n.
#'
#' @family wtw
#' @seealso [write_wtw_sparse_project()], which writes the project;
#'   [load_wtw_sparse_matrices()] to load its matrices.
#' @export
#'
#' @examples
#' # A sparse project of the species and weight layers of a small
#' # NAT_DATA-like folder, for an AOI (see write_wtw_sparse_project())
#' natdata_dir <- system.file("extdata", "natdata", package = "constechr")
#' aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")
#' project_dir <- file.path(tempdir(), "wtw_sparse_read")
#'
#' if (requireNamespace("prioritizr", quietly = TRUE) &&
#'   requireNamespace("readxl", quietly = TRUE)) {
#'   layers <- read_natdata_metadata(natdata_dir)
#'   keep <- layers$type == "weight" | layers$file_name == "features.rds"
#'   create_wtw_planning_units(aoi, natdata_dir, project_dir)
#'   rij <- extract_wtw_natdata_sparse(
#'     natdata_dir, project_dir,
#'     layers = layers[keep, ], progress = NULL
#'   )
#'   metadata <- wtw_layer_metadata(
#'     data.frame(
#'       file = rij$metadata_file, subdir = rij$subdir,
#'       n_values = rij$n_values, max = rij$max, product_id = rij$product_id
#'     ),
#'     read_natdata_metadata(natdata_dir, active_only = FALSE),
#'     read_natdata_species_metadata(natdata_dir)
#'   )
#'   write_wtw_sparse_project(project_dir, metadata)
#'
#'   x <- read_wtw_sparse_project(file.path(project_dir, "wtw"))
#'   x[, c("file", "row", "name", "type", "goal")]
#' }
read_wtw_sparse_project <- function(wtw_dir) {
  call <- environment()
  check_wtw_dir(wtw_dir, call)
  needed <- file.path(
    wtw_dir,
    c("layers.csv", "boundary.rds", "planning_units.tif", "pu_cells.rds")
  )
  missing <- needed[!file.exists(needed)]
  if (length(missing) > 0) {
    cli::cli_abort(
      c(
        "{.arg wtw_dir} must hold the files {.fn write_wtw_sparse_project}
        writes.",
        "x" = "Missing: {.file {missing}}.",
        "i" = "Run {.fn write_wtw_sparse_project} first, or give its output
        folder as {.arg wtw_dir}."
      ),
      call = call
    )
  }
  layers <- utils::read.csv(
    needed[1],
    colClasses = "character", na.strings = "", check.names = FALSE
  )
  check_sparse_project_layers(layers, wtw_dir, needed[1], call)
}

#' Load the matrices of a sparse Where To Work project
#'
#' Loads the layers, boundary and planning units of a sparse Where To Work
#' (WTW) project, as [write_wtw_sparse_project()] writes it, for a scripted
#' solve: one matrix of layers by planning units for each type, as
#' prioritizr and wheretowork's `min_set_result()` take them.
#'
#' @param wtw_dir The sparse project folder: a single folder path, as for
#'   [read_wtw_sparse_project()].
#' @param layers The project's layer table. The default,
#'   `read_wtw_sparse_project(wtw_dir)`, reads it; give it to load from a
#'   table already read. It needs the columns `file`, `row`, `name` and
#'   `type`, and is checked as [read_wtw_sparse_project()] checks it.
#' @param names The layers to load: `NULL` (the default) for all, or a
#'   character vector of names from `layers$name`, in any order.
#'
#' @section Method:
#' 1. **Planning units**: `pu_cells.rds` is read; `n`, its length, is the
#'    number of planning units. It must be a vector of numbers with no
#'    missing value.
#' 2. **Boundary**: `boundary.rds` is read and must be `n` by `n`. It is
#'    returned as written: a `Matrix::dsCMatrix` in metres.
#' 3. **Matrices**: each file in `unique(layers$file)` that holds a layer in
#'    `names` is read whole, one at a time, then freed; a file with no
#'    layer in `names` is not read (nor checked). Each file read must be a
#'    `Matrix::dgCMatrix` with `n` columns and the row names of its
#'    `layers` rows in `row` order, no more and no fewer. Its rows in
#'    `names` are kept, by `type`.
#' 4. **Binding**: each type's kept rows are bound ([rbind()]) in the
#'    order of `layers`' files (first appearance), then `row`. A type with
#'    no layer kept is a 0-row `dgCMatrix` with `n` columns.
#'
#' Values are returned as written: no rule is applied, and goals, which are
#' in `layers`, are not range-checked (ADR 0037). Memory: the kept rows,
#' plus the largest file read, plus the boundary; nationally the species
#' file `ncc_sdm` alone is about 10 GB.
#'
#' @return A list:
#'   - `theme`, `weight`, `include` and `exclude`: `Matrix::dgCMatrix`,
#'     layers by planning units, with the layers' names as row names (`NULL`
#'     for 0 rows) and no column names; column `j` is planning unit `j`;
#'   - `boundary`: `boundary.rds`, planning units by planning units, in
#'     metres; off the diagonal the length of the edge two planning units
#'     share, on it each planning unit's perimeter;
#'   - `pu_cells`: `pu_cells.rds`, the template cell number of each
#'     planning unit.
#'
#' @family wtw
#' @seealso [read_wtw_sparse_project()] for the layer table;
#'   [write_wtw_sparse_project()], which writes the project.
#' @export
#'
#' @examples
#' # A sparse project of the species and weight layers of a small
#' # NAT_DATA-like folder, for an AOI (see write_wtw_sparse_project())
#' natdata_dir <- system.file("extdata", "natdata", package = "constechr")
#' aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")
#' project_dir <- file.path(tempdir(), "wtw_sparse_load")
#'
#' if (requireNamespace("prioritizr", quietly = TRUE) &&
#'   requireNamespace("readxl", quietly = TRUE)) {
#'   layers <- read_natdata_metadata(natdata_dir)
#'   keep <- layers$type == "weight" | layers$file_name == "features.rds"
#'   create_wtw_planning_units(aoi, natdata_dir, project_dir)
#'   rij <- extract_wtw_natdata_sparse(
#'     natdata_dir, project_dir,
#'     layers = layers[keep, ], progress = NULL
#'   )
#'   metadata <- wtw_layer_metadata(
#'     data.frame(
#'       file = rij$metadata_file, subdir = rij$subdir,
#'       n_values = rij$n_values, max = rij$max, product_id = rij$product_id
#'     ),
#'     read_natdata_metadata(natdata_dir, active_only = FALSE),
#'     read_natdata_species_metadata(natdata_dir)
#'   )
#'   write_wtw_sparse_project(project_dir, metadata)
#'
#'   wtw_dir <- file.path(project_dir, "wtw")
#'   x <- load_wtw_sparse_matrices(wtw_dir)
#'   lapply(x[c("theme", "weight", "include", "exclude")], dim)
#'
#'   # Only some layers, from a table already read
#'   table <- read_wtw_sparse_project(wtw_dir)
#'   x <- load_wtw_sparse_matrices(wtw_dir, table, names = table$name[1])
#'   rownames(x$theme)
#' }
load_wtw_sparse_matrices <- function(wtw_dir,
                                     layers = read_wtw_sparse_project(wtw_dir),
                                     names = NULL) {
  call <- environment()
  check_wtw_dir(wtw_dir, call)
  if (!is.data.frame(layers)) {
    cli::cli_abort(
      "{.arg layers} must be a data frame, such as
      {.fn read_wtw_sparse_project} returns, not
      {.obj_type_friendly {layers}}.",
      call = call
    )
  }
  layers <- check_sparse_project_layers(
    layers, wtw_dir, "{.arg layers}", call,
    columns = c("file", "row", "name", "type")
  )
  if (is.null(names)) {
    keep <- rep(TRUE, nrow(layers))
  } else {
    if (!is.character(names) || anyNA(names)) {
      cli::cli_abort(
        "{.arg names} must be {.code NULL} or a character vector of layer
        names, not {.obj_type_friendly {names}}.",
        call = call
      )
    }
    unknown <- setdiff(names, layers$name)
    if (length(unknown) > 0) {
      cli::cli_abort(
        c(
          "{.arg names} must be names of {.arg layers}.",
          "x" = "Unknown: {.val {unknown}}."
        ),
        call = call
      )
    }
    keep <- layers$name %in% names
  }

  pu_path <- file.path(wtw_dir, "pu_cells.rds")
  pu_cells <- readRDS(pu_path)
  if (!is.numeric(pu_cells) || !is.null(dim(pu_cells)) || anyNA(pu_cells)) {
    cli::cli_abort(
      "{.file {pu_path}} must hold a vector of cell numbers with no missing
      value.",
      call = call
    )
  }
  n <- length(pu_cells)
  bm_path <- file.path(wtw_dir, "boundary.rds")
  boundary <- readRDS(bm_path)
  if (!identical(as.numeric(dim(boundary)), as.numeric(c(n, n)))) {
    cli::cli_abort(
      c(
        "{.file {bm_path}} must be {n} by {n}, one row and column per
        planning unit of {.file pu_cells.rds}.",
        "x" = "Its dimensions: {.val {if (is.null(dim(boundary))) 'none' else
        dim(boundary)}}."
      ),
      call = call
    )
  }

  types <- c("theme", "weight", "include", "exclude")
  pieces <- stats::setNames(rep(list(list()), length(types)), types)
  for (file in unique(layers$file)) {
    part <- which(layers$file == file)
    part <- part[order(layers$row[part])]
    if (!any(keep[part])) {
      next
    }
    path <- file.path(wtw_dir, file)
    rij <- readRDS(path)
    ok <- inherits(rij, "dgCMatrix") && ncol(rij) == n &&
      identical(rownames(rij), layers$name[part])
    if (!ok) {
      cli::cli_abort(
        c(
          "The matrix {.file {path}} does not match {.file layers.csv} and
          {.file pu_cells.rds}.",
          "i" = "It must be a {.cls dgCMatrix} with {n} column{?s}, one per
          planning unit, and the row names {.file layers.csv} gives its rows,
          in {.field row} order."
        ),
        call = call
      )
    }
    for (type in types) {
      rows <- keep[part] & layers$type[part] == type
      if (any(rows)) {
        pieces[[type]][[length(pieces[[type]]) + 1]] <-
          rij[which(rows), , drop = FALSE]
      }
    }
    rm(rij)
    gc()
  }
  out <- lapply(pieces, function(x) {
    if (length(x) == 0) {
      return(Matrix::sparseMatrix(
        i = integer(), j = integer(), x = numeric(), dims = c(0L, n)
      ))
    }
    if (length(x) == 1) x[[1]] else do.call(rbind, x)
  })
  c(out, list(boundary = boundary, pu_cells = pu_cells))
}

#' Check a sparse project folder argument
#'
#' @param wtw_dir The value given.
#' @param call The environment that errors name.
#' @return `wtw_dir`, invisibly; an error if it is not a single path to an
#'   existing folder.
#' @noRd
check_wtw_dir <- function(wtw_dir, call) {
  if (!assertthat::is.string(wtw_dir) || is.na(wtw_dir) || !nzchar(wtw_dir)) {
    cli::cli_abort(
      "{.arg wtw_dir} must be a single folder path, not
      {.obj_type_friendly {wtw_dir}}.",
      call = call
    )
  }
  if (!dir.exists(wtw_dir)) {
    cli::cli_abort(
      c(
        "{.arg wtw_dir} must be an existing folder.",
        "x" = "{.file {wtw_dir}} does not exist or is a file."
      ),
      call = call
    )
  }
  invisible(wtw_dir)
}

#' Type and check the layer table of a sparse project
#'
#' @param layers The table: read as text from `layers.csv`, or a data frame
#'   given; only its text columns are typed.
#' @param wtw_dir The sparse project folder.
#' @param where What errors call the table: a file path, or cli markup
#'   such as `"{.arg layers}"`.
#' @param call The environment that errors name.
#' @param columns The columns it must have.
#' @return `layers`, typed as `write_wtw_sparse_project()` returns its table,
#'   with row names 1 to n; an error if a check fails.
#' @noRd
check_sparse_project_layers <- function(layers, wtw_dir, where, call,
                                        columns = c(
                                          "file", "row", "name", "type",
                                          "theme", "goal"
                                        )) {
  what <- if (grepl("{", where, fixed = TRUE)) where else "{.file {where}}"
  abort <- function(message, bullets) {
    cli::cli_abort(
      c(paste(what, message), bullets),
      call = call, .envir = parent.frame()
    )
  }
  absent <- setdiff(columns, names(layers))
  if (length(absent) > 0) {
    abort(
      "must have the columns of a sparse project's {.file layers.csv}.",
      c("x" = "Missing column{?s}: {.field {absent}}.")
    )
  }
  numbers <- list(
    row = "integer", n_pu = "integer", n_values = "integer",
    goal = "double", total = "double", min_nonzero = "double",
    max = "double"
  )
  for (column in intersect(names(numbers), names(layers))) {
    v <- layers[[column]]
    if (is.character(v)) {
      num <- suppressWarnings(as.numeric(v))
      bad <- which(!is.na(v) & is.na(num))
    } else if (is.numeric(v)) {
      num <- as.numeric(v)
      bad <- integer()
    } else {
      num <- rep(NA_real_, length(v))
      bad <- which(!is.na(v))
    }
    if (numbers[[column]] == "integer") {
      bad <- union(bad, which(!is.na(num) & num != round(num)))
    }
    if (length(bad) > 0) {
      abort(
        "must have numbers in {.field {column}}.",
        c("x" = "Not {?a number/numbers}: row{?s} {bad}.")
      )
    }
    layers[[column]] <- if (numbers[[column]] == "integer") {
      as.integer(num)
    } else {
      num
    }
  }

  missing_name <- which(is.na(layers$name) | !nzchar(layers$name))
  if (length(missing_name) > 0) {
    abort(
      "must name every layer.",
      c("x" = "No {.field name}: row{?s} {missing_name}.")
    )
  }
  repeated <- unique(layers$name[duplicated(layers$name)])
  if (length(repeated) > 0) {
    abort(
      "must have unique layer names.",
      c("x" = "Repeated: {.val {repeated}}.")
    )
  }
  types <- c("theme", "weight", "include", "exclude")
  bad_type <- which(is.na(layers$type) | !layers$type %in% types)
  if (length(bad_type) > 0) {
    abort(
      "must have a {.field type} of {.or {.val {types}}}.",
      c(
        "x" = "Not one of them: {.val {layers$name[bad_type]}} ({.val
        {layers$type[bad_type]}})."
      )
    )
  }
  if (anyNA(layers$file) || anyNA(layers$row)) {
    abort(
      "must give every layer's {.field file} and {.field row}.",
      c(
        "x" = "Missing for {.val {layers$name[is.na(layers$file) |
        is.na(layers$row)]}}."
      )
    )
  }
  files <- unique(layers$file)
  absent_files <- files[!file.exists(file.path(wtw_dir, files))]
  if (length(absent_files) > 0) {
    abort(
      "lists matrix files that do not exist in {.arg wtw_dir}.",
      c("x" = "Missing: {.file {absent_files}}.")
    )
  }
  bad_rows <- files[vapply(files, function(f) {
    rows <- layers$row[layers$file == f]
    !identical(sort(rows), seq_along(rows))
  }, logical(1))]
  if (length(bad_rows) > 0) {
    abort(
      "must number each file's rows 1 to n, once each.",
      c("x" = "Not so for {.file {bad_rows}}.")
    )
  }
  rownames(layers) <- NULL
  layers
}
