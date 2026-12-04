#' Extract NAT_DATA layers into sparse Where To Work inputs
#'
#' Extracts the layers of a NAT_DATA folder (ConsTech's shared national data)
#' for a Where To Work (WTW) project's planning units as sparse matrices
#' (rij matrices), for an area of interest (AOI) or nationally, and writes
#' them with a layer table to the project's `rij` folder. It is the sparse
#' format's step 03 of wtw-data-prep2 (ADR 0031), the counterpart of
#' [extract_wtw_natdata()], which writes one GeoTIFF per layer: the layers,
#' names and values are the same, only the storage differs.
#'
#' @inheritParams extract_wtw_natdata
#' @param project_dir The WTW project folder: a single folder path, under
#'   which `rij_dir` is written. Missing folders, `project_dir` included, are
#'   created. Where the project lives is each tool's own setting.
#' @param aoi_raster The planning units, either:
#'   - a raster on the template's grid, as a path to a raster file or a
#'     `SpatRaster` with one layer: every cell that is not `NA` and where the
#'     template has data is a planning unit, whatever its value, the same
#'     planning units as [extract_wtw_natdata()] extracts for. The default is
#'     the project's `aoi/pu_1km.tif`, as [create_wtw_planning_units()]
#'     writes it; or
#'   - `NULL` for national inputs: every template cell with data is a
#'     planning unit.
#' @param layers The layers to extract: a data frame with one row per layer
#'   and a `file` column of full file paths (GeoTIFFs on the template's grid,
#'   or `.rds` rij matrices built on the template), as
#'   [read_natdata_metadata()] returns. These columns are used when present:
#'   - `prefix`: put before each feature's name (`NA` or absent for none);
#'   - `datatype`: the data type the values are converted to, one of
#'     terra's types. Needed for every `.rds` layer; a GeoTIFF layer without
#'     one takes its file's stored type, as [extract_wtw_natdata()] does;
#'   - `type`: the layer's role in a WTW project (`theme`, `weight`,
#'     `include`, ...), needed for every GeoTIFF layer, as it names the
#'     layer's group;
#'   - `subdir`: the layer's NAT_DATA folder (the catalogue's `path`), which
#'     names a GeoTIFF layer's group and is written to `layers.csv`;
#'   - `product_id`: written to `layers.csv`.
#'
#'   Other columns are ignored. The default is the active layers of
#'   `natdata_dir`'s catalogue; pass some of its rows to extract only those
#'   layers.
#' @param rij_dir The folder the files are written to, as a path relative to
#'   `project_dir`. The default, `"rij"`, is the folder wtw-data-prep2's
#'   sparse steps 04 and 05 read.
#' @param round_int A single logical, as in [convert_to_datatype()]: `TRUE`
#'   (the default) rounds values halves away from zero before an integer data
#'   type, as [extract_wtw_natdata()] writes them; `FALSE` cuts the decimals
#'   off.
#' @param max_values A single whole number, 0 or more, or `Inf`, passed to
#'   [rij_layer_stats()]: layers with at most this many distinct values,
#'   zeros included, have them in `layers.csv`'s `values` column. The
#'   default, 5, is the number wtw-data-prep2's step 05 expects.
#' @param overwrite A single logical: `TRUE` (the default) replaces existing
#'   files; `FALSE` stops with an error, before any layer is read, if a file
#'   to write exists.
#' @param progress `NULL` for no progress messages, or a function called
#'   before each layer (row of `layers`) is extracted as
#'   `progress(i, n, layer)`, with the layer's number `i`, the number of
#'   layers `n` and the layer's path `layer`. The default prints a short
#'   message naming the layer, since a national extraction can take a while.
#'
#' @section Method:
#' 1. **Template**: [natdata_template()] opens `template_file` in
#'    `natdata_dir`, by default `_1km/idx.tif`, the national grid of 1 km
#'    cells in Canada_Albers_WGS_1984; only which of its cells have data is
#'    used.
#' 2. **Planning units**: with `aoi_raster`, its cells that are not `NA`
#'    where the template has data, matched by position on the shared grid as
#'    in [clip_rij_matrix()], in terra's cell order; with
#'    `aoi_raster = NULL`, every template cell with data, in cell order.
#'    Planning unit `j`
#'    is column `j` of every matrix. Raster, not vector, operations: nothing
#'    is resampled and no areas are computed.
#' 3. **Each layer**, one at a time, in the order of `layers`:
#'    - An `.rds` rij matrix (one column per template cell with data) is
#'      read whole. Nationally it is used as it is, with no copy; for an AOI
#'      its planning-unit columns are kept.
#'    - A GeoTIFF is read as an rij matrix with
#'      `prioritizr::rij_matrix()`, as [read_rij_matrix()] does: nationally
#'      on the template; for an AOI, the layer and the template are first
#'      cropped to `aoi_raster`'s extent and the layer is read on the cropped
#'      template, whose cells with data in the AOI are the planning units in
#'      the same order. Cropping does not change any cell's value, so the
#'      values are those of a national read, in much less time. `NA` becomes
#'      0.
#'    - Features (rows) with no values in the planning units (every value 0
#'      or `NA`) are dropped before conversion, named in a message, and
#'      listed in `dropped_layers.csv`, as [extract_wtw_natdata()] drops
#'      them; a layer left with none is skipped.
#'    - The values are converted to the layer's `datatype` with
#'      [convert_to_datatype()] (with `round_int`), so they are what
#'      writing the standard format's GeoTIFF and reading it back gives.
#'      A matrix whose stored values are all 1 is left as it is, since every
#'      type holds 1. Features left with no values by conversion are kept,
#'      as the standard format writes them as GeoTIFFs of zeros. A value the
#'      data type cannot hold is an error naming the layer: the standard
#'      format would write NoData there and lose planning units in step 05.
#'    - **Names**: each feature is named `prefix` followed by the `.rds`
#'      row name, or the GeoTIFF's file name without its extension (its
#'      layer names, for a file with several layers), the standard format's
#'      GeoTIFF file name without `.tif`.
#'    - Memory is freed ([gc()]) after each layer. Statistics are computed
#'      from the stored values ([rij_layer_stats()]); nothing is made dense.
#' 4. **Groups**: each `.rds` layer is a group named after its file name
#'    without its extension, written to `<rij_dir>/species/<group>.rds`.
#'    GeoTIFF layers are grouped by `type` and the last folder of `subdir`,
#'    as `<type>_<folder>` (`theme_habitat`, `include_includes`,
#'    `weight_carbon`, ...; `<type>` alone when `subdir` is empty), one
#'    matrix per group with its layers' features in the order of `layers`,
#'    written to `<rij_dir>/<group>.rds` after the group's last layer is
#'    extracted. A group with no features left is not written. Names must be
#'    unique across all groups.
#'
#' Arguments, `aoi_raster`, the template, the layers (files exist, GeoTIFFs
#' on the template's grid, data types, types, group files and GeoTIFF
#' feature names unique) and the output files are checked before any layer
#' is read. A name repeated by an `.rds` layer is found when it is read; the
#' error names the layer, and the files written before it are kept.
#'
#' @section Files written:
#' In `<project_dir>/<rij_dir>/`:
#' - `planning_units.tif`: the planning-unit ids, 1 to the number of
#'   planning units, as `INT4U`, `NA` elsewhere, in one band named `pu`, on
#'   `aoi_raster`'s grid and extent, or the template's for national inputs;
#' - `pu_cells.rds`: an integer vector, the template cell number of each
#'   planning unit;
#' - the group matrices: `Matrix::dgCMatrix`, features by planning units,
#'   with the features' names as row names and no column names;
#' - `layers.csv`: one row per feature of the matrices, as returned (see
#'   Value), written with [utils::write.csv()] (`row.names = FALSE`) with
#'   `NA` as an empty field. Doubles are written with the fewest significant
#'   digits (15 to 17) that read back identical with [utils::read.csv()], so
#'   a `FLT4S` value such as 0.10000000149011612 survives. The `values`
#'   column holds the distinct values in the same form, separated by commas
#'   without spaces, and is empty where there are more than `max_values`;
#' - `dropped_layers.csv`: the `group`, `name` and `reason` of each
#'   feature dropped, the reason being
#'   `"no values in the planning units"`, written in the same way (only the
#'   header when none is dropped).
#'
#' wtw-data-prep2's sparse steps 04 and 05 read `layers.csv` (its
#' `metadata_file`, `subdir`, `product_id`, `n_values`, `max` and `values`
#' columns) and the matrices. Decisions are recorded in ADR 0031 and ADR
#' 0032.
#'
#' @return The layer table, invisibly: a data frame with one row per feature
#'   of the matrices written, by group in the order written, and the columns
#'   `group`, `file` (the matrix file, relative to `rij_dir`), `row` (the
#'   feature's row in it), `name`, `metadata_file` (`<name>.tif`, the
#'   standard format's file name), `subdir`, `product_id`, `type` and
#'   `datatype` (from `layers`), then the columns of [rij_layer_stats()]
#'   other than `name` (`min`, `max`, `n_values`, `n_nonzero`, `total`,
#'   `min_nonzero`, `max_nonzero`, `n_values_nonzero` and the list column
#'   `values`) over the planning units.
#'
#' @family wtw
#' @seealso [extract_wtw_natdata()] for the standard format;
#'   [create_wtw_planning_units()], which writes `aoi/pu_1km.tif`;
#'   [convert_to_datatype()] and [rij_layer_stats()], which it calls.
#' @export
#'
#' @examples
#' # A small NAT_DATA-like folder: a 10 x 10 template and a catalogue of
#' # three active layers. features.rds has a feature "cover" and the theme
#' # layer cover.tif has the same prefix, T_, so both would be named T_cover:
#' # extract the species and the weight layers
#' natdata_dir <- system.file("extdata", "natdata", package = "constechr")
#' layers <- read_natdata_metadata(natdata_dir)
#' keep <- layers$type == "weight" | layers$file_name == "features.rds"
#' layers <- layers[keep, ]
#' project_dir <- file.path(tempdir(), "wtw_sparse")
#'
#' # National inputs: every template cell with data is a planning unit
#' if (requireNamespace("prioritizr", quietly = TRUE)) {
#'   x <- extract_wtw_natdata_sparse(
#'     natdata_dir, project_dir,
#'     aoi_raster = NULL, layers = layers, progress = NULL
#'   )
#'   x[, c("group", "name", "datatype", "n_nonzero", "max", "n_values")]
#'   list.files(file.path(project_dir, "rij"), recursive = TRUE)
#'
#'   # The species matrix: 3 features by 96 planning units, cover's values
#'   # rounded for INT1U
#'   rij <- readRDS(file.path(project_dir, "rij", "species", "features.rds"))
#'   dim(rij)
#'   rij["T_cover", rij["T_cover", ] > 0]
#'
#'   # For an AOI: write its planning units (step 02), then extract; sp_b has
#'   # no values in it, so it is dropped
#'   aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")
#'   pu <- create_wtw_planning_units(aoi, natdata_dir, project_dir)
#'   x <- extract_wtw_natdata_sparse(
#'     natdata_dir, project_dir,
#'     layers = layers, progress = NULL
#'   )
#'   x[, c("group", "name", "n_nonzero", "max")]
#'   read.csv(file.path(project_dir, "rij", "dropped_layers.csv"))
#' }
extract_wtw_natdata_sparse <- function(natdata_dir, project_dir,
                                       aoi_raster = file.path(
                                         project_dir, "aoi", "pu_1km.tif"
                                       ),
                                       layers = read_natdata_metadata(
                                         natdata_dir
                                       ),
                                       rij_dir = "rij", round_int = TRUE,
                                       max_values = 5, overwrite = TRUE,
                                       progress = function(i, n, layer) {
                                         cli::cli_inform(
                                           "Layer {i} of {n}: {basename(layer)}"
                                         )
                                       },
                                       template_file = "_1km/idx.tif") {
  call <- environment()
  check_natdata_dir(natdata_dir, call)
  check_natdata_file(template_file, call, arg = "template_file")
  check_project_dir(project_dir, call, null_ok = FALSE)
  check_project_file(rij_dir, "rij_dir", call, folder = TRUE)
  check_flag(round_int, "round_int", call)
  check_max_values(max_values, call)
  check_flag(overwrite, "overwrite", call)
  if (!is.null(progress) && !is.function(progress)) {
    cli::cli_abort(
      "{.arg progress} must be {.code NULL} or a function, not
      {.obj_type_friendly {progress}}.",
      call = call
    )
  }
  if (!is.null(aoi_raster)) {
    is_path <- assertthat::is.string(aoi_raster) && !is.na(aoi_raster)
    if (is_path && !file.exists(aoi_raster)) {
      cli::cli_abort(
        c(
          "{.arg aoi_raster} must be an existing file or {.code NULL};
          {.file {aoi_raster}} does not exist.",
          "i" = "Write the project's planning units with
          {.fn create_wtw_planning_units} first, or use {.code aoi_raster =
          NULL} for national inputs."
        ),
        call = call
      )
    }
    aoi_raster <- as_raster_layer(aoi_raster, "aoi_raster", call)
  }
  template <- open_natdata_template(natdata_dir, template_file, call)
  plan <- sparse_layers(layers, template, call)

  out_dir <- file.path(project_dir, rij_dir)
  outputs <- file.path(
    out_dir,
    c(
      "planning_units.tif", "pu_cells.rds", "layers.csv",
      "dropped_layers.csv", unique(plan$file)
    )
  )
  inputs <- c(plan$path, if (!is.null(aoi_raster)) raster_source(aoi_raster))
  is_input <- outputs[path_key(outputs) %in% path_key(inputs)]
  if (length(is_input) > 0) {
    cli::cli_abort(
      c(
        "The output files must not be input files.",
        "x" = "Input file{?s}: {.file {is_input}}.",
        "i" = "Use another {.arg rij_dir}."
      ),
      call = call
    )
  }
  if (!overwrite) {
    check_no_existing_files(outputs, call)
  }
  pus <- sparse_planning_units(aoi_raster, template, call)

  create_dir(out_dir)
  write_planning_units(pus, file.path(out_dir, "planning_units.tif"))
  saveRDS(as.integer(pus$cells), file.path(out_dir, "pu_cells.rds"))

  n <- nrow(plan)
  last <- tapply(seq_len(n), plan$group, max)
  pending <- list()
  seen <- character()
  tables <- list()
  dropped <- list()
  for (i in seq_len(n)) {
    path <- plan$path[i]
    group <- plan$group[i]
    if (!is.null(progress)) {
      progress(i, n, path)
    }
    x <- tryCatch(
      {
        x <- sparse_layer(plan[i, ], template, pus, round_int, call)
        if (!is.null(x$rij)) {
          check_new_names(rownames(x$rij), seen, call)
        }
        x
      },
      error = function(e) abort_layer(e, i, n, path, call)
    )
    if (length(x$dropped) > 0) {
      dropped[[length(dropped) + 1]] <- data.frame(
        group = group, name = x$dropped,
        reason = "no values in the planning units"
      )
    }
    if (!is.null(x$rij)) {
      seen <- c(seen, rownames(x$rij))
      pending[[group]] <- c(pending[[group]], list(list(
        rij = x$rij, layer = plan[i, ]
      )))
    }
    rm(x)
    if (i == last[[group]] && !is.null(pending[[group]])) {
      tables[[length(tables) + 1]] <- write_sparse_group(
        pending[[group]], group, plan$file[i], out_dir, max_values
      )
      pending[[group]] <- NULL
    }
    gc()
  }

  table <- sparse_layer_table(tables)
  write_sparse_csv(table, file.path(out_dir, "layers.csv"))
  dropped <- do.call(rbind, c(
    list(data.frame(
      group = character(), name = character(), reason = character()
    )),
    dropped
  ))
  write_sparse_csv(dropped, file.path(out_dir, "dropped_layers.csv"))
  invisible(table)
}

#' The layers to extract into sparse inputs, checked, with their groups
#'
#' @param layers The `layers` argument of `extract_wtw_natdata_sparse()`.
#' @param template A one-layer `SpatRaster`.
#' @param call The environment that errors name.
#' @return A data frame, one row per layer: `path`, `kind` (`"raster"` or
#'   `"rij"`), `prefix` (`""` for none), `datatype`, `subdir`, `type`,
#'   `product_id`, `group`, `file` (relative to `rij_dir`) and `features`
#'   (a list column: a GeoTIFF's feature names, `NULL` for an `.rds` layer).
#'   An error if a layer cannot be extracted as asked (see
#'   `extract_wtw_natdata_sparse()`'s Method).
#' @noRd
sparse_layers <- function(layers, template, call) {
  if (!is.data.frame(layers)) {
    cli::cli_abort(
      c(
        "{.arg layers} must be a data frame of layers, not
        {.obj_type_friendly {layers}}.",
        "i" = "{.fn read_natdata_metadata} returns a NAT_DATA catalogue."
      ),
      call = call
    )
  }
  table <- as_layers(layers, "file", call)
  # raster_layer_features() reads the kind of each layer from `type`
  table$type <- layer_types(table, call)
  table$kind <- table$type
  if (any(table$kind == "raster")) {
    check_prioritizr(call)
  }
  features <- raster_layer_features(table, template, call)
  n <- nrow(table)
  table$type <- layer_column(layers, "type", call)
  table$product_id <- if ("product_id" %in% names(layers)) {
    layers$product_id
  } else {
    rep(NA, n)
  }

  table$prefix[is.na(table$prefix)] <- ""
  bad <- unique(table$prefix[grepl(bad_file_name_chars(), table$prefix)])
  if (length(bad) > 0) {
    cli::cli_abort(
      c(
        "The {.field prefix} column of {.arg layers} must not contain
        characters not allowed in file names.",
        "x" = "Not allowed: {.str {bad}}."
      ),
      call = call
    )
  }

  types <- table$datatype
  types[!is.na(types) & !nzchar(types)] <- NA
  known <- terra_datatypes()
  bad <- unique(types[!is.na(types) & !types %in% known])
  if (length(bad) > 0) {
    cli::cli_abort(
      c(
        "The {.field datatype} column of {.arg layers} must hold terra's data
        types.",
        "x" = "Not allowed: {.str {bad}}.",
        "i" = "Use {.or {.str {known}}}."
      ),
      call = call
    )
  }
  for (i in which(is.na(types) & table$kind == "raster")) {
    stored <- unique(features[[i]]$datatype)
    if (length(stored) == 1 && !is.na(stored) && nzchar(stored)) {
      types[i] <- stored
    }
  }
  untyped <- unique(table$path[is.na(types)])
  if (length(untyped) > 0) {
    cli::cli_abort(
      c(
        "Every layer in {.arg layers} needs a data type, to convert its
        values to.",
        "x" = "No {.field datatype}: {.file {untyped}}.",
        "i" = "Give it in a {.field datatype} column of {.arg layers}."
      ),
      call = call
    )
  }
  table$datatype <- types

  is_rij <- table$kind == "rij"
  no_type <- is.na(table$type) | !nzchar(table$type)
  untyped <- unique(table$path[!is_rij & no_type])
  if (length(untyped) > 0) {
    cli::cli_abort(
      c(
        "Every GeoTIFF layer in {.arg layers} needs a {.field type}, which
        names its group.",
        "x" = "No {.field type}: {.file {untyped}}."
      ),
      call = call
    )
  }
  folder <- gsub("\\\\", "/", ifelse(is.na(table$subdir), "", table$subdir))
  folder <- basename(sub("/+$", "", folder))
  folder[folder %in% c(".", "")] <- ""
  table$group <- ifelse(
    is_rij, file_stem(table$path),
    ifelse(nzchar(folder), paste0(table$type, "_", folder), table$type)
  )
  table$file <- ifelse(
    is_rij, paste0("species/", table$group, ".rds"),
    paste0(table$group, ".rds")
  )
  check_sparse_groups(table, call)

  table$features <- lapply(seq_len(n), function(i) {
    if (is_rij[i]) NULL else features[[i]]$names
  })
  names <- unlist(lapply(which(!is_rij), function(i) {
    paste0(table$prefix[i], table$features[[i]])
  }))
  repeated <- unique(names[duplicated(names)])
  if (length(repeated) > 0) {
    cli::cli_abort(
      c(
        "Feature names must be unique, but GeoTIFF layers in {.arg layers}
        repeat {.str {repeated}}.",
        "i" = "Give the layers different {.field prefix} values, or remove
        the repeated rows."
      ),
      call = call
    )
  }
  table
}

#' Check that each group is written to one file, and each `.rds` layer once
#'
#' @param table The table from `sparse_layers()`, with `group` and `file`.
#' @param call The environment that errors name.
#' @return `table`, invisibly; an error if two `.rds` layers would write the
#'   same file, or two groups have the same name or file (ignoring case).
#' @noRd
check_sparse_groups <- function(table, call) {
  rij_files <- tolower(table$file[table$kind == "rij"])
  repeated <- unique(table$path[table$kind == "rij"][duplicated(rij_files)])
  if (length(repeated) > 0) {
    cli::cli_abort(
      c(
        "Each {.file .rds} layer is a group of its own, written to
        {.file species/<file name>.rds}, so their file names must differ
        (ignoring case).",
        "x" = "Repeated: {.file {repeated}}."
      ),
      call = call
    )
  }
  groups <- unique(table[c("group", "file")])
  repeated <- unique(groups$group[
    duplicated(tolower(groups$group)) | duplicated(tolower(groups$file))
  ])
  if (length(repeated) > 0) {
    cli::cli_abort(
      c(
        "Group names must be unique (ignoring case).",
        "x" = "Repeated: {.str {repeated}}.",
        "i" = "An {.file .rds} layer's group is its file name without the
        extension; a GeoTIFF layer's is {.code <type>_<folder>}."
      ),
      call = call
    )
  }
  invisible(table)
}

#' The planning units of sparse inputs
#'
#' @param aoi_raster A one-layer `SpatRaster` on the template's grid, or
#'   `NULL` for every template cell with data.
#' @param template A one-layer `SpatRaster`.
#' @param call The environment that errors name.
#' @return A list: `j`, the rij column of each planning unit (`NULL`
#'   nationally, for every column); `cells`, their template cell numbers;
#'   `n`, the number of template cells with data; `grid`, the raster
#'   `planning_units.tif` is written on (`aoi_raster` or the template);
#'   `local`, each planning unit's cell in `grid`; and `crop`, `NULL`
#'   nationally, else a list of `template`, the template cropped to
#'   `aoi_raster`'s extent, and `j`, each planning unit's rij column on it.
#'   An error if `aoi_raster` has no planning units.
#' @noRd
sparse_planning_units <- function(aoi_raster, template, call) {
  if (is.null(aoi_raster)) {
    cells <- terra::cells(template)
    return(list(
      j = NULL, cells = cells, n = length(cells), grid = template,
      local = cells, crop = NULL
    ))
  }
  columns <- rij_aoi_columns(aoi_raster, template, call)
  if (length(columns$j) == 0) {
    cli::cli_abort(
      "{.arg aoi_raster} has no planning units: none of its cells that are
      not {.code NA} are where the template has data.",
      call = call
    )
  }
  local <- terra::cellFromXY(
    aoi_raster, terra::xyFromCell(template, columns$cells)
  )
  cropped <- terra::crop(template, terra::ext(aoi_raster))
  crop_j <- rij_aoi_columns(aoi_raster, cropped, call)$j
  list(
    j = columns$j, cells = columns$cells, n = columns$n, grid = aoi_raster,
    local = local, crop = list(template = cropped, j = crop_j)
  )
}

#' Write the planning-unit ids to `planning_units.tif`
#'
#' @param pus The list from `sparse_planning_units()`.
#' @param path The output path, in an existing folder.
#' @return `path`, invisibly.
#' @noRd
write_planning_units <- function(pus, path) {
  x <- terra::rast(pus$grid, nlyrs = 1, names = "pu")
  v <- rep(NA_real_, terra::ncell(x))
  v[pus$local] <- seq_along(pus$local)
  terra::values(x) <- v
  rm(v)
  terra::writeRaster(x, path, datatype = "INT4U", overwrite = TRUE)
  invisible(path)
}

#' Read one layer over the planning units, drop empty features and convert
#'
#' @param layer One row of the table from `sparse_layers()`.
#' @param template A one-layer `SpatRaster`.
#' @param pus The list from `sparse_planning_units()`.
#' @param round_int As in `extract_wtw_natdata_sparse()`.
#' @param call The environment that errors name.
#' @return A list: `rij`, the layer's converted `dgCMatrix` over the
#'   planning units with its features' names (prefixed), or `NULL` when no
#'   feature is left; `dropped`, the names (prefixed) of the features dropped
#'   with no values.
#' @noRd
sparse_layer <- function(layer, template, pus, round_int, call) {
  path <- layer$path
  national <- is.null(pus$crop)
  if (layer$kind == "raster") {
    if (national) {
      rij <- rij_from_raster(path, template, call)
    } else {
      x <- terra::crop(terra::rast(path), terra::ext(pus$crop$template))
      rij <- rij_from_raster(x, pus$crop$template, call)
      rm(x)
    }
    rownames(rij) <- layer$features[[1]]
    j <- pus$crop$j
  } else {
    rij <- rij_from_rds(
      path, template, call,
      cells = pus$n, what = "The layer's file"
    )
    j <- pus$j
  }
  if (nrow(rij) == 0) {
    cli::cli_inform("Skipped {.file {path}}: it has no features.")
    return(list(rij = NULL, dropped = character()))
  }
  check_rij_rownames(rij, call, what = "the layer's rij matrix")
  features <- rownames(rij)
  if (!is.null(j)) {
    rij <- rij[, j, drop = FALSE]
  }
  rij <- rij_drop_empty(rij, path, "the planning units")
  dropped <- setdiff(features, rownames(rij))
  dropped <- paste0(rep(layer$prefix, length(dropped)), dropped)
  if (nrow(rij) == 0) {
    return(list(rij = NULL, dropped = dropped))
  }
  rownames(rij) <- paste0(layer$prefix, rownames(rij))
  list(
    rij = sparse_convert(rij, layer$datatype, round_int, call),
    dropped = dropped
  )
}

#' Convert a layer's values to its data type
#'
#' @param rij A `dgCMatrix`.
#' @param datatype One of terra's data types.
#' @param round_int As in `convert_to_datatype()`.
#' @param call The environment that errors name.
#' @return `rij` with its values converted (`rij` itself when every stored
#'   value is 1, which every type holds); an error if conversion makes any
#'   value `NA`.
#' @noRd
sparse_convert <- function(rij, datatype, round_int, call) {
  x <- rij@x
  if (length(x) > 0 && isTRUE(min(x) == 1 && max(x) == 1)) {
    return(rij)
  }
  na_before <- sum(is.na(x))
  rm(x)
  out <- convert_to_datatype(rij, datatype, round_int)
  n_bad <- sum(is.na(out@x)) - na_before
  if (n_bad > 0) {
    limits <- paste(
      format(datatype_limits(datatype), big.mark = ",", trim = TRUE),
      collapse = " to "
    )
    cli::cli_abort(
      c(
        "{n_bad} value{?s} of the layer can't be held by its data type,
        {.str {datatype}}, and would be NoData.",
        "i" = paste(
          "{.str {datatype}} holds", paste0(limits, ";"),
          "the standard format would",
          "write NoData there and lose planning units in step 05."
        ),
        "i" = "Check the layer's {.field datatype} in {.arg layers}."
      ),
      call = call
    )
  }
  out
}

#' Check that features' names are not already used by another layer
#'
#' @param names The names of a layer's features.
#' @param seen The names of the features of the layers before it.
#' @param call The environment that errors name.
#' @return `names`, invisibly; an error naming those already used.
#' @noRd
check_new_names <- function(names, seen, call) {
  repeated <- names[names %in% seen]
  if (length(repeated) > 0) {
    cli::cli_abort(
      c(
        "Feature names must be unique across groups, but the layer repeats
        {.str {repeated}}.",
        "i" = "Give the layers different {.field prefix} values in
        {.arg layers}, or remove the repeated rows."
      ),
      call = call
    )
  }
  invisible(names)
}

#' Write a group's matrix and return its rows of the layer table
#'
#' @param parts A list with one element per layer of the group with
#'   features: a list of `rij`, the layer's converted matrix, and `layer`,
#'   its row of the table from `sparse_layers()`.
#' @param group The group's name.
#' @param file The group's file, relative to `out_dir`.
#' @param out_dir The output folder.
#' @param max_values As in `extract_wtw_natdata_sparse()`.
#' @return The group's rows of the layer table, before `values` is
#'   formatted.
#' @noRd
write_sparse_group <- function(parts, group, file, out_dir, max_values) {
  # One layer's matrix is used as it is (no copy); rbind() of dgCMatrix
  # objects gives a dgCMatrix
  rij <- if (length(parts) == 1) {
    parts[[1]]$rij
  } else {
    do.call(rbind, lapply(parts, `[[`, "rij"))
  }
  meta <- do.call(rbind, lapply(parts, function(p) {
    k <- nrow(p$rij)
    data.frame(
      subdir = rep(p$layer$subdir, k),
      product_id = rep(p$layer$product_id, k),
      type = rep(p$layer$type, k),
      datatype = rep(p$layer$datatype, k),
      stringsAsFactors = FALSE
    )
  }))
  rm(parts)
  path <- file.path(out_dir, file)
  create_dir(dirname(path))
  saveRDS(rij, path)
  stats <- rij_layer_stats(rij, max_values)
  out <- data.frame(
    group = group, file = file, row = seq_len(nrow(rij)), name = stats$name,
    metadata_file = paste0(stats$name, ".tif"), meta,
    stringsAsFactors = FALSE
  )
  cbind(out, stats[names(stats) != "name"])
}

#' The layer table of sparse inputs
#'
#' @param tables The groups' tables from `write_sparse_group()`.
#' @return One data frame, with the columns of `write_sparse_group()`'s
#'   tables (none of them when `tables` is empty) and row names 1 to n.
#' @noRd
sparse_layer_table <- function(tables) {
  if (length(tables) == 0) {
    stats <- rij_layer_stats(
      Matrix::sparseMatrix(
        i = integer(), j = integer(), x = numeric(), dims = c(0, 0)
      )
    )
    out <- data.frame(
      group = character(), file = character(), row = integer(),
      name = character(), metadata_file = character(),
      subdir = character(), product_id = integer(), type = character(),
      datatype = character(), stringsAsFactors = FALSE
    )
    return(cbind(out, stats[names(stats) != "name"]))
  }
  out <- do.call(rbind, tables)
  rownames(out) <- NULL
  out
}

#' Write a table of the sparse inputs to a CSV file
#'
#' Doubles are written with the fewest significant digits that read back
#' identical, and a list column (`values`) as its values separated by commas.
#'
#' @param x A data frame.
#' @param path The output path.
#' @return `path`, invisibly.
#' @noRd
write_sparse_csv <- function(x, path) {
  quote <- which(vapply(x, function(v) is.character(v) || is.list(v), TRUE))
  for (k in seq_along(x)) {
    v <- x[[k]]
    if (is.list(v)) {
      x[[k]] <- vapply(v, function(values) {
        if (is.null(values)) {
          NA_character_
        } else {
          paste(exact_numbers(values), collapse = ",")
        }
      }, character(1))
    } else if (is.double(v)) {
      x[[k]] <- exact_numbers(v)
    }
  }
  utils::write.csv(
    x, path,
    row.names = FALSE, na = "", quote = if (length(quote)) quote else FALSE
  )
  invisible(path)
}

#' Numbers as text that reads back identical
#'
#' @param x A double vector.
#' @return Each value with the fewest significant digits, 15 to 17, that
#'   [as.numeric()] reads back as the same double (`"Inf"` and `"-Inf"` for
#'   infinities); `NA` for `NA` and `NaN`.
#' @noRd
exact_numbers <- function(x) {
  out <- rep(NA_character_, length(x))
  todo <- which(!is.na(x))
  for (digits in 15:17) {
    if (length(todo) == 0) {
      break
    }
    text <- sprintf(paste0("%.", digits, "g"), x[todo])
    same <- as.numeric(text) == x[todo]
    if (digits == 17) {
      same[] <- TRUE
    }
    out[todo[same]] <- text[same]
    todo <- todo[!same]
  }
  out
}
