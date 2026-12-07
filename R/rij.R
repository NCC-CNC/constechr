#' Read a layer as an rij matrix
#'
#' Reads one data layer as an rij matrix on a template raster (such as the
#' national 1 km template), the form constechr uses to extract national data
#' for an area of interest. An rij matrix is a sparse matrix of feature
#' values: one row per feature (`i`), one column per template cell with data
#' (`j`, a planning unit in prioritizr's terms), as made by
#' [prioritizr::rij_matrix()]. A GeoTIFF on the template is converted; a
#' prebuilt rij matrix saved as an `.rds` file (such as NAT_DATA's species
#' layers) is read as it is.
#'
#' @param x The layer: a path to a raster file (such as a GeoTIFF) or to an
#'   `.rds` file holding an rij matrix, or a `SpatRaster`. A raster must be on
#'   the template's grid (same CRS, extent and resolution); use
#'   [align_raster()] first if it is not. It may have several layers, one row
#'   each.
#' @param template The template raster that defines the matrix's columns: a
#'   `SpatRaster` with one layer and a CRS, or a path to a raster file. Only
#'   which of its cells have data (are not `NA`) is used, not its values.
#' @param type What `x` holds, one of:
#'   - `"auto"` (the default): from `x`. A `SpatRaster`, or a file ending in
#'     `.tif` or `.tiff`, is a raster; a file ending in `.rds` is an rij
#'     matrix (case is ignored), as wtw-data-prep2 decided by file extension.
#'     Any other extension is an error; set `type`.
#'   - `"raster"`: a raster in any format terra reads.
#'   - `"rij"`: an `.rds` file holding an rij matrix, whatever its extension.
#'
#' @section Method:
#' - **Columns**: one per template cell with data (not `NA`), in terra's
#'   cell order (row by row from the top-left cell), so column `j` is the
#'   `j`-th template cell with data. Template cells that are `NA` have no
#'   column. This is the layout of [prioritizr::rij_matrix()] with the
#'   template as the planning units.
#' - **Raster layers**: converted with `prioritizr::rij_matrix(template, x)`
#'   (in blocks of rows for large rasters). Each template cell with data
#'   takes the layer's value in the same cell: no resampling, reprojection
#'   or areas, so `x` must already be on the template's grid. `NA` in the
#'   layer becomes 0, zeros are not stored, and values are kept as they are
#'   (doubles, not rounded). Values in template cells that are `NA` are
#'   dropped.
#' - **Row names**: for a path to a one-layer raster file, the file name
#'   without its extension (for example `Forest_ha.tif` gives `Forest_ha`),
#'   as wtw-data-prep2 named them, because layer names in national data are
#'   often generic (such as `Band_1`); for a file with several layers, or a
#'   `SpatRaster`, the layer names.
#' - **`.rds` files**: read with [base::readRDS()] and returned unchanged. The
#'   file must hold a `dgCMatrix` with unique row names and one column per
#'   template cell with data; only the number of columns can be checked
#'   against the template, not that the matrix was built on it.
#'
#' Method choices are recorded in ADR 0011. Converting rasters needs the
#' prioritizr package, which is suggested, not imported.
#'
#' @return A sparse matrix (`Matrix::dgCMatrix`) with one row per feature,
#'   named, and one column per template cell with data, without column names.
#'   Cells where a feature is 0 or `NA` are not stored.
#'
#' @family rij
#' @seealso [align_raster()] to put a raster on the template's grid first.
#' @export
#'
#' @examples
#' template <- system.file("extdata", "template.tif", package = "constechr")
#' rij <- system.file("extdata", "rij.rds", package = "constechr")
#'
#' # A prebuilt rij matrix: 3 features by the template's 96 cells with data
#' x <- read_rij_matrix(rij, template)
#' dim(x)
#' rownames(x)
#'
#' # A GeoTIFF on the template, converted (needs prioritizr). The template
#' # itself gives one row, named after the file, holding each cell's number.
#' if (requireNamespace("prioritizr", quietly = TRUE)) {
#'   index <- read_rij_matrix(template, template)
#'   index[, 1:5]
#' }
read_rij_matrix <- function(x, template, type = "auto") {
  call <- environment()
  check_rij_type(type, call)
  template <- as_template(template, call)
  type <- rij_layer_type(x, type, call)
  rij <- if (type == "raster") {
    rij_from_raster(x, template, call)
  } else {
    rij_from_rds(x, template, call)
  }
  check_rij_rownames(rij, call)
  rij
}

#' Check the `type` argument of `read_rij_matrix()`
#'
#' @param type The value given.
#' @param call The environment that errors name.
#' @return `type`, invisibly; an error if it is not `"auto"`, `"raster"` or
#'   `"rij"`.
#' @noRd
check_rij_type <- function(type, call) {
  types <- c("auto", "raster", "rij")
  if (!assertthat::is.string(type) || !type %in% types) {
    cli::cli_abort(
      "{.arg type} must be one of {.or {.str {types}}}.",
      call = call
    )
  }
  invisible(type)
}

#' What a layer holds: a raster or an rij matrix
#'
#' @param x The `x` argument of `read_rij_matrix()`.
#' @param type `"auto"`, `"raster"` or `"rij"`.
#' @param call The environment that errors name.
#' @return `"raster"` or `"rij"`; an error if `x` is not a `SpatRaster` or
#'   an existing file, is a `SpatRaster` with `type = "rij"`, or has an
#'   extension that `"auto"` does not know.
#' @noRd
rij_layer_type <- function(x, type, call) {
  if (inherits(x, "SpatRaster")) {
    if (type == "rij") {
      cli::cli_abort(
        "{.arg x} is a {.cls SpatRaster}, so {.arg type} must be
        {.str auto} or {.str raster}, not {.str rij}.",
        call = call
      )
    }
    return("raster")
  }
  if (!assertthat::is.string(x) || is.na(x)) {
    cli::cli_abort(
      "{.arg x} must be a file path or a {.cls SpatRaster}, not
      {.obj_type_friendly {x}}.",
      call = call
    )
  }
  if (!file.exists(x)) {
    cli::cli_abort(
      "{.arg x} must be an existing file; {.file {x}} does not exist.",
      call = call
    )
  }
  if (type != "auto") {
    return(type)
  }
  type <- type_from_extension(x)
  if (!is.na(type)) {
    return(type)
  }
  cli::cli_abort(
    c(
      "Can't tell from its extension whether {.arg x} is a raster or an rij
      matrix.",
      "i" = "Set {.arg type} to {.str raster} or {.str rij}."
    ),
    call = call
  )
}

#' A layer's type from its file extension
#'
#' @param path File paths.
#' @return For each path, `"raster"` for `.tif` and `.tiff`, `"rij"` for
#'   `.rds` (ignoring case), and `NA` for any other or no extension.
#' @noRd
type_from_extension <- function(path) {
  extension <- tolower(regmatches(path, regexpr("[^./\\\\]*$", path)))
  extension[!grepl("\\.[^./\\\\]*$", path)] <- ""
  type <- rep(NA_character_, length(path))
  type[extension %in% c("tif", "tiff")] <- "raster"
  type[extension == "rds"] <- "rij"
  type
}

#' Whether prioritizr is installed
#'
#' A function of its own so tests can mock it.
#'
#' @return `TRUE` or `FALSE`.
#' @noRd
prioritizr_installed <- function() {
  requireNamespace("prioritizr", quietly = TRUE)
}

#' Check that prioritizr is installed, to convert rasters to rij matrices
#'
#' @param call The environment that errors name.
#' @return `TRUE`, invisibly; an error if prioritizr is not installed.
#' @noRd
check_prioritizr <- function(call) {
  if (!prioritizr_installed()) {
    cli::cli_abort(
      c(
        "The {.pkg prioritizr} package is needed to convert a raster to an
        rij matrix.",
        "i" = "Install it with {.code install.packages(\"prioritizr\")}."
      ),
      call = call
    )
  }
  invisible(TRUE)
}

#' A raster layer as an rij matrix
#'
#' @param x A path to a raster file or a `SpatRaster`.
#' @param template A one-layer `SpatRaster`.
#' @param call The environment that errors name.
#' @return A `dgCMatrix`, one row per layer: named after the file for a path
#'   to a one-layer file, else after the layers. An error if prioritizr is not
#'   installed or `x` is not on the template's grid.
#' @noRd
rij_from_raster <- function(x, template, call) {
  check_prioritizr(call)
  path <- if (assertthat::is.string(x)) x else NULL
  x <- as_raster_layer(x, "x", call, one_layer = FALSE)
  same_grid <- terra::compareGeom(x, template, stopOnError = FALSE)
  if (!same_grid) {
    cli::cli_abort(
      c(
        "{.arg x} must be on the {.arg template}'s grid (same CRS, extent
        and resolution).",
        "i" = "Align it first with {.fn align_raster}."
      ),
      call = call
    )
  }
  rij <- prioritizr::rij_matrix(template, x)
  if (!is.null(path) && terra::nlyr(x) == 1) {
    rownames(rij) <- file_stem(path)
  }
  rij
}

#' An rij matrix read from an `.rds` file
#'
#' @param x A path to an `.rds` file.
#' @param template A one-layer `SpatRaster`.
#' @param call The environment that errors name.
#' @param cells The number of template cells with data, if already known
#'   (it is counted from `template` otherwise).
#' @param what What errors call the file, at the start of a sentence:
#'   `"{.arg x}"` (the default), or for example `"The layer"`.
#' @return The `dgCMatrix` the file holds; an error if it cannot be read,
#'   holds something else, or has a column count that does not match the
#'   template's cells with data.
#' @noRd
rij_from_rds <- function(x, template, call,
                         cells = terra::global(template, "notNA")[[1]],
                         what = "{.arg x}") {
  rij <- tryCatch(readRDS(x), error = function(e) NULL)
  if (is.null(rij)) {
    cli::cli_abort(
      paste(what, "could not be read as an {.file .rds} file."),
      call = call
    )
  }
  if (!inherits(rij, "dgCMatrix")) {
    cli::cli_abort(
      paste(
        what, "must hold an rij matrix (a {.cls dgCMatrix}), not",
        "{.obj_type_friendly {rij}}."
      ),
      call = call
    )
  }
  if (ncol(rij) != cells) {
    cli::cli_abort(
      c(
        paste(
          what, "must have one column per {.arg template} cell with data."
        ),
        "x" = "It has {ncol(rij)} column{?s}; the template has {cells}
        cell{?s} with data."
      ),
      call = call
    )
  }
  rij
}

#' Check an rij matrix's row names
#'
#' @param rij A `dgCMatrix`.
#' @param call The environment that errors name.
#' @param arg The argument errors name: `"x"` (the default) for a matrix
#'   read from `x` by `read_rij_matrix()`, or the name of an argument that is
#'   the matrix itself, such as `"rij"`.
#' @param what `NULL` (the default) to name the matrix after `arg`, or what
#'   errors call it, such as `"the layer's rij matrix"`.
#' @return `rij`, invisibly; an error if its row names are missing, empty or
#'   not unique.
#' @noRd
check_rij_rownames <- function(rij, call, arg = "x", what = NULL) {
  if (is.null(what)) {
    what <- if (arg == "x") "the rij matrix from {.arg x}" else "{.arg {arg}}"
  }
  names <- rownames(rij)
  if (is.null(names) || anyNA(names) || !all(nzchar(names))) {
    cli::cli_abort(
      paste("Every row of", what, "must have a name."),
      call = call
    )
  }
  duplicated <- unique(names[duplicated(names)])
  if (length(duplicated) > 0) {
    cli::cli_abort(
      paste(
        "The row names of", what, "must be unique; repeated:",
        "{.str {duplicated}}."
      ),
      call = call
    )
  }
  invisible(rij)
}

#' Clip an rij matrix to an area of interest
#'
#' Keeps the columns of an rij matrix that fall in an area of interest
#' (AOI), so national data read with [read_rij_matrix()] can be turned into
#' rasters for the AOI only. An rij matrix is a sparse matrix of feature
#' values: one row per feature (`i`), one column per template cell with data
#' (`j`, a planning unit in prioritizr's terms), as made by
#' [prioritizr::rij_matrix()]. By default, rows (features) with no values in
#' the AOI are dropped, and a message names them.
#'
#' @param rij The rij matrix: a `Matrix::dgCMatrix` with unique row names and
#'   one column per `template` cell with data, in terra's cell order, as
#'   [read_rij_matrix()] returns.
#' @param aoi_raster The AOI as a raster: a `SpatRaster` with one layer, or a
#'   path to a raster file, on the template's grid (same CRS, resolution and
#'   cell origin). Its extent may be the template's full extent or any part
#'   of it, such as the cropped raster [rasterize_aoi()] returns. Every cell
#'   that is not `NA` is in the AOI, whatever its value.
#' @param template The template raster the rij matrix was built on: a
#'   `SpatRaster` with one layer and a CRS, or a path to a raster file. Only
#'   which of its cells have data (are not `NA`) is used, not its values.
#' @param drop_empty A single logical. `TRUE` (the default) drops rows with
#'   no values in the AOI (every value 0 or `NA`) and names them in a
#'   message; wtw-data-prep2 dropped them silently. `FALSE` keeps every row.
#'
#' @section Method:
#' - **AOI cells**: the cells of `aoi_raster` that are not `NA`, matched to
#'   the template's cells by position on the shared grid (whole row and
#'   column offsets from the template's top-left cell), with no resampling
#'   or reprojection. AOI cells outside the template's extent, or where the
#'   template is `NA`, have no column in `rij` and are left out.
#' - **Columns**: the template's cells with data are counted in terra's cell
#'   order (row by row from the top-left cell) to find each AOI cell's column
#'   in `rij`; the template is read in blocks of rows, so a national template
#'   is not held in memory whole. `rij` is subset to those columns, keeping
#'   their order; nothing is bound to `rij` first, so a large matrix is not
#'   copied whole.
#' - **Rows** (`drop_empty = TRUE`): a row is kept if at least one of its
#'   values in the AOI is neither 0 nor `NA`; negative values count. Kept
#'   rows keep their order.
#' - **Values** are not changed: no rounding, no areas.
#'
#' Method choices are recorded in ADR 0012.
#'
#' @return A sparse matrix (`Matrix::dgCMatrix`) with the kept rows of
#'   `rij`, named, and one column per AOI cell with template data, in
#'   terra's cell order, without column names. With no such cells it has no
#'   columns (and, with `drop_empty = TRUE`, no rows).
#'
#' @family rij
#' @seealso [rasterize_aoi()] to make `aoi_raster`.
#' @export
#'
#' @examples
#' template <- system.file("extdata", "template.tif", package = "constechr")
#' aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")
#' rij <- read_rij_matrix(
#'   system.file("extdata", "rij.rds", package = "constechr"),
#'   template
#' )
#' dim(rij)
#'
#' # The AOI's cells on the template: cells 34 35 36 44 45 46 54 55 56
#' aoi_raster <- rasterize_aoi(aoi, template, cells = "touches")
#'
#' # One column per AOI cell; sp_b has no values in the AOI, so it is dropped
#' x <- clip_rij_matrix(rij, aoi_raster, template)
#' as.matrix(x)
#'
#' # Keep every row
#' dim(clip_rij_matrix(rij, aoi_raster, template, drop_empty = FALSE))
clip_rij_matrix <- function(rij, aoi_raster, template, drop_empty = TRUE) {
  call <- environment()
  check_rij(rij, call)
  aoi_raster <- as_raster_layer(aoi_raster, "aoi_raster", call)
  template <- as_template(template, call)
  check_flag(drop_empty, "drop_empty", call)
  columns <- rij_aoi_columns(aoi_raster, template, call)
  if (ncol(rij) != columns$n) {
    cli::cli_abort(
      c(
        "{.arg rij} must have one column per {.arg template} cell with
        data.",
        "x" = "It has {ncol(rij)} column{?s}; the template has
        {columns$n} cell{?s} with data."
      ),
      call = call
    )
  }
  rij_clip_columns(rij, columns$j, drop_empty)
}

#' Check that an argument is an rij matrix with row names
#'
#' @param rij The value given.
#' @param call The environment that errors name.
#' @return `rij`, invisibly; an error if it is not a `dgCMatrix` or its row
#'   names are missing, empty or repeated.
#' @noRd
check_rij <- function(rij, call) {
  if (!inherits(rij, "dgCMatrix")) {
    cli::cli_abort(
      "{.arg rij} must be an rij matrix (a {.cls dgCMatrix}), not
      {.obj_type_friendly {rij}}.",
      call = call
    )
  }
  check_rij_rownames(rij, call, arg = "rij")
}

#' The columns of an rij matrix that an AOI raster's cells fall in
#'
#' Worked out once per AOI and template, so a caller that clips many layers
#' to the same AOI can reuse it with `rij_clip_columns()`.
#'
#' @param aoi_raster A one-layer `SpatRaster`.
#' @param template A one-layer `SpatRaster` with a CRS.
#' @param call The environment that errors name.
#' @return A list: `j`, the rij column of each AOI cell with template data,
#'   increasing; `cells`, those cells' terra cell numbers in the template;
#'   `n`, the number of template cells with data (the rij matrix's column
#'   count). An error if `aoi_raster` is not on the template's grid or does
#'   not overlap it.
#' @noRd
rij_aoi_columns <- function(aoi_raster, template, call) {
  offset <- grid_offset(aoi_raster, template, call)
  local <- terra::cells(aoi_raster)
  row <- terra::rowFromCell(aoi_raster, local) + offset[2]
  col <- terra::colFromCell(aoi_raster, local) + offset[1]
  inside <- row >= 1 & row <= terra::nrow(template) &
    col >= 1 & col <= terra::ncol(template)
  cells <- (row[inside] - 1) * terra::ncol(template) + col[inside]
  columns <- template_columns(template, cells)
  has_data <- !is.na(columns$j)
  list(
    j = columns$j[has_data],
    cells = cells[has_data],
    n = columns$n
  )
}

#' Where an AOI raster sits on a template's grid
#'
#' @param x A one-layer `SpatRaster` (the `aoi_raster` argument).
#' @param template A `SpatRaster` with a CRS.
#' @param call The environment that errors name.
#' @return The whole number of template columns and rows from the template's
#'   top-left cell to `x`'s, as `c(col, row)`; an error if `x` has no CRS or
#'   another CRS, resolution or cell origin, or does not overlap the
#'   template.
#' @noRd
grid_offset <- function(x, template, call) {
  res <- terra::res(template)
  offset <- c(
    (terra::xmin(x) - terra::xmin(template)) / res[1],
    (terra::ymax(template) - terra::ymax(x)) / res[2]
  )
  tolerance <- 1e-6
  same_grid <- !is.na(sf::st_crs(x)) &&
    terra::same.crs(x, template) &&
    all(abs(terra::res(x) - res) <= tolerance * res) &&
    all(abs(offset - round(offset)) <= tolerance)
  if (!same_grid) {
    cli::cli_abort(
      c(
        "{.arg aoi_raster} must be on the {.arg template}'s grid (same CRS,
        resolution and cell origin).",
        "i" = "Make it with {.fn rasterize_aoi} on the template, or align it
        with {.fn align_raster}."
      ),
      call = call
    )
  }
  if (!extents_overlap(terra::ext(x), terra::ext(template))) {
    cli::cli_abort(
      "{.arg aoi_raster} does not overlap the {.arg template}.",
      call = call
    )
  }
  round(offset)
}

#' The rij columns of template cells
#'
#' Reads the template in blocks of rows (`terra::blocks()`) and counts its
#' cells with data in terra's cell order.
#'
#' @param template A one-layer `SpatRaster`.
#' @param cells Template cell numbers, increasing.
#' @return A list: `j`, the rij column of each cell (its rank among the
#'   template's cells with data), `NA` where the template is `NA`; `n`, the
#'   number of template cells with data.
#' @noRd
template_columns <- function(template, cells) {
  ncol <- terra::ncol(template)
  j <- rep(NA_real_, length(cells))
  before <- 0
  blocks <- terra::blocks(template)
  terra::readStart(template)
  on.exit(terra::readStop(template))
  for (b in seq_len(blocks$n)) {
    first <- (blocks$row[b] - 1) * ncol
    v <- terra::readValues(template, blocks$row[b], blocks$nrows[b], 1, ncol)
    has_data <- !is.na(v)
    here <- cells > first & cells <= first + length(v)
    if (any(here)) {
      local <- cells[here] - first
      rank <- before + cumsum(has_data)[local]
      rank[!has_data[local]] <- NA
      j[here] <- rank
    }
    before <- before + sum(has_data)
  }
  list(j = j, n = before)
}

#' Keep given columns of an rij matrix, and optionally its non-empty rows
#'
#' @param rij A `dgCMatrix` with row names.
#' @param j The columns to keep, increasing.
#' @param drop_empty A single logical: drop the rows with no value other
#'   than 0 or `NA` in the kept columns, and name them in a message.
#' @param layer `NULL` (the default) for a message naming the `rij`
#'   argument, or the path of the layer `rij` was read from, for a message
#'   naming it (from `extract_layers()`), which says the layer is skipped
#'   when every row is dropped.
#' @return The clipped `dgCMatrix`.
#' @noRd
rij_clip_columns <- function(rij, j, drop_empty, layer = NULL) {
  x <- rij[, j, drop = FALSE]
  if (!drop_empty) {
    return(x)
  }
  rij_drop_empty(x, layer)
}

#' Drop the rows of an rij matrix with no values
#'
#' @param x A `dgCMatrix` with row names.
#' @param layer `NULL` (the default) for a message naming the `rij`
#'   argument, or the path of the layer `x` was read from, for a message
#'   naming it, which says the layer is skipped when every row is dropped.
#' @param where Where the values are looked for, for the message: `"the
#'   AOI"` (the default) or, for example, `"the planning units"`.
#' @return `x` without the rows that have no value other than 0 or `NA`,
#'   which are named in a message; `x` itself (not a copy) when none is
#'   dropped.
#' @noRd
rij_drop_empty <- function(x, layer = NULL, where = "the AOI") {
  keep <- rij_row_counts(x, nonzero = TRUE) > 0
  dropped <- rownames(x)[!keep]
  if (length(dropped) == 0) {
    return(x)
  }
  if (is.null(layer)) {
    cli::cli_inform(
      "Dropped {length(dropped)} row{?s} of {.arg rij} with no values in
      {where}: {.val {dropped}}."
    )
  } else if (any(keep)) {
    cli::cli_inform(
      "Dropped {length(dropped)} row{?s} of {.file {layer}} with no values
      in {where}: {.val {dropped}}."
    )
  } else {
    cli::cli_inform(
      "Skipped {.file {layer}}: no values in {where}."
    )
  }
  x[keep, , drop = FALSE]
}

#' Count the stored values in each row of an rij matrix
#'
#' Works through the stored values in chunks, so the only vectors made are a
#' chunk long: no index or logical vector as long as the stored values (3.5
#' GB each for 875 million values) is made.
#'
#' @param x A `dgCMatrix`.
#' @param nonzero `FALSE` (the default) to count every stored value; `TRUE`
#'   to count only those that are neither 0 nor `NA` (or `NaN`).
#' @param chunk The number of stored values handled at a time.
#' @return An integer vector, one count per row of `x`.
#' @noRd
rij_row_counts <- function(x, nonzero = FALSE, chunk = 2^24) {
  n_rows <- nrow(x)
  counts <- integer(n_rows)
  n <- length(x@i)
  for (k in seq_len(ceiling(n / chunk))) {
    idx <- seq.int((k - 1) * chunk + 1, min(k * chunk, n))
    i <- x@i[idx]
    if (nonzero) {
      v <- x@x[idx]
      i <- i[!is.na(v) & v != 0]
    }
    counts <- counts + tabulate(i + 1L, nbins = n_rows)
  }
  counts
}

#' Rebuild rasters from an rij matrix
#'
#' Turns the rows of an rij matrix clipped to an area of interest (AOI) back
#' into rasters on the template's grid, one layer per row, cropped to the AOI
#' raster's extent. An rij matrix is a sparse matrix of feature values: one
#' row per feature (`i`), one column per template cell with data (`j`, a
#' planning unit in prioritizr's terms), as made by
#' [prioritizr::rij_matrix()]. Use it after [clip_rij_matrix()] to get the
#' AOI's national data as rasters; it builds them in memory and writes
#' nothing.
#'
#' @param rij The rij matrix clipped to the AOI: a `Matrix::dgCMatrix` with
#'   at least one row, unique row names, and one column per AOI cell with
#'   template data, in terra's cell order, as [clip_rij_matrix()] returns
#'   for the same `aoi_raster` and `template`.
#' @param template The template raster the rij matrix was built on: a
#'   `SpatRaster` with one layer and a CRS, or a path to a raster file. It
#'   sets the output's grid and CRS; only which of its cells have data (are
#'   not `NA`) is used, not its values.
#' @param aoi_raster The AOI as a raster, as given to [clip_rij_matrix()]: a
#'   `SpatRaster` with one layer, or a path to a raster file, on the
#'   template's grid (same CRS, resolution and cell origin). Every cell that
#'   is not `NA` is in the AOI, whatever its value. Its extent sets the
#'   output's extent.
#'
#' @section Method:
#' - **Grid**: the template's grid (CRS, resolution and cell origin) cropped
#'   to `aoi_raster`'s extent; where `aoi_raster` reaches past the
#'   template's edge, to the part inside the template. No resampling or
#'   reprojection.
#' - **Cells**: the AOI cells with template data are worked out from
#'   `aoi_raster` and `template` as in [clip_rij_matrix()] (the cells of
#'   `aoi_raster` that are not `NA`, where the template is not `NA`, in
#'   terra's cell order), and column `j` of `rij` fills the `j`-th of them.
#'   The template is read in blocks of rows, so a national template is not
#'   held in memory whole.
#' - **Values**: each layer holds its row's values in those cells, 0 where
#'   the row stores no value, and `NA` in every other cell (outside the AOI,
#'   or where the template is `NA`). Values are kept as they are: doubles,
#'   not rounded and no areas; rounding for an integer file type is a choice
#'   made when writing.
#' - **Layer names**: the row names of `rij`.
#'
#' Method choices are recorded in ADR 0013.
#'
#' @return A `SpatRaster` held in memory, with one layer per row of `rij`,
#'   named after the rows, on the template's grid and CRS, cropped to
#'   `aoi_raster`'s extent within the template: the row's values in the AOI
#'   cells with template data and `NA` elsewhere.
#'
#' @family rij
#' @seealso [rasterize_aoi()] to make `aoi_raster`.
#' @export
#'
#' @examples
#' template <- system.file("extdata", "template.tif", package = "constechr")
#' aoi <- system.file("extdata", "aoi.gpkg", package = "constechr")
#' rij <- read_rij_matrix(
#'   system.file("extdata", "rij.rds", package = "constechr"),
#'   template
#' )
#'
#' # The AOI's cells on the template: a 3 x 3 block, cells 34 to 56
#' aoi_raster <- rasterize_aoi(aoi, template, cells = "touches")
#' x <- clip_rij_matrix(rij, aoi_raster, template)
#'
#' # One layer per row of x, on the AOI raster's 3 x 3 cells
#' r <- rij_matrix_to_raster(x, template, aoi_raster)
#' r
#' terra::values(r)
rij_matrix_to_raster <- function(rij, template, aoi_raster) {
  call <- environment()
  if (inherits(rij, "dgCMatrix") && nrow(rij) == 0) {
    cli::cli_abort(
      c(
        "{.arg rij} must have at least one row, for the raster's layers.",
        "i" = "A raster cannot have no layers."
      ),
      call = call
    )
  }
  check_rij(rij, call)
  template <- as_template(template, call)
  aoi_raster <- as_raster_layer(aoi_raster, "aoi_raster", call)
  columns <- rij_aoi_columns(aoi_raster, template, call)
  if (ncol(rij) != length(columns$cells)) {
    cli::cli_abort(
      c(
        "{.arg rij} must have one column per {.arg aoi_raster} cell with
        {.arg template} data.",
        "x" = "It has {ncol(rij)} column{?s}; {.arg aoi_raster} has
        {length(columns$cells)} cell{?s} with template data.",
        "i" = "Clip it first with {.fn clip_rij_matrix}."
      ),
      call = call
    )
  }
  rij_fill_grid(rij, rij_aoi_grid(aoi_raster, template, columns$cells))
}

#' The output grid of an AOI's rasters, and where its cells fall in it
#'
#' Worked out once per AOI and template, so a caller that builds many
#' layers for the same AOI can reuse it with `rij_fill_grid()`.
#'
#' @param aoi_raster A one-layer `SpatRaster` on the template's grid.
#' @param template A one-layer `SpatRaster`.
#' @param cells The template cell numbers of the AOI cells with template
#'   data, in terra's cell order (`rij_aoi_columns()$cells`).
#' @return A list: `grid`, a `SpatRaster` with no values, the template's
#'   grid cropped to `aoi_raster`'s extent; `local`, the cell of `grid` each
#'   of `cells` falls in.
#' @noRd
rij_aoi_grid <- function(aoi_raster, template, cells) {
  grid <- terra::crop(terra::rast(template), terra::ext(aoi_raster))
  local <- terra::cellFromXY(grid, terra::xyFromCell(template, cells))
  list(grid = grid, local = local)
}

#' Rasters from the rows of a clipped rij matrix
#'
#' @param rij A `dgCMatrix` with at least one row, named, and one column per
#'   cell of `aoi_grid$local`.
#' @param aoi_grid The list `rij_aoi_grid()` returns.
#' @return A `SpatRaster` in memory, one layer per row of `rij`, named after
#'   the rows: the row's values in its cells, 0 where none is stored, `NA`
#'   elsewhere.
#' @noRd
rij_fill_grid <- function(rij, aoi_grid) {
  grid <- aoi_grid$grid
  values <- matrix(NA_real_, terra::ncell(grid), nrow(rij))
  values[aoi_grid$local, ] <- as.matrix(Matrix::t(rij))
  x <- terra::rast(grid, nlyrs = nrow(rij), names = rownames(rij))
  terra::values(x) <- values
  x
}

#' Per-layer statistics of an rij matrix
#'
#' Computes statistics for each row (layer) of an rij matrix from its stored
#' values, without a dense copy, so they can be worked out for national
#' matrices with hundreds of millions of values. An rij matrix is a sparse
#' matrix of feature values: one row per feature (`i`), one column per
#' planning unit (`j`), as made by [prioritizr::rij_matrix()] or
#' [read_rij_matrix()]. The statistics over every column, zeros included,
#' are those a GeoTIFF of the layer over the planning units gives, so the
#' sparse WTW inputs can build the same metadata as the standard format
#' (ADR 0031).
#'
#' @param rij The rij matrix: a `Matrix::dgCMatrix` with unique row names,
#'   one row per layer and one column per planning unit. It may have no
#'   rows or no columns.
#' @param max_values A single whole number, 0 or more, or `Inf`: rows with
#'   at most this many distinct values (zeros included) get them in the
#'   `values` column. The default, 5, covers small legends such as presence
#'   and absence; 0 gives none (`NULL` for every row).
#'
#' @section Method:
#' - **Which values count**: column `j` of a row holds the value stored
#'   there, or 0 where nothing is stored. Stored `NA` (and `NaN`) values are
#'   ignored, as `na.rm = TRUE` does: their columns hold no value at all,
#'   not 0. Stored zeros count as zeros, not as non-zero values.
#' - **Over every column** (`min`, `max`, `n_values`): the values of every
#'   column, zeros included, as `terra::as.data.frame(na.rm = TRUE)` gives
#'   them for the layer as a raster over the planning units (for example
#'   from [rij_matrix_to_raster()]). A row has a zero if any column is not
#'   stored or stores 0. `n_values` is the number of distinct values,
#'   counting 0 once if any column holds it. A row with no non-zero values
#'   has `min` and `max` 0, and `n_values` 1, or 0 when no column holds a
#'   value (no columns, or every column a stored `NA`).
#' - **Over the non-zero values** (`n_nonzero`, `total`, `min_nonzero`,
#'   `max_nonzero`, `n_values_nonzero`): the stored values that are neither
#'   0 nor `NA`. With none, `n_nonzero`, `total` and `n_values_nonzero` are
#'   0, and `min_nonzero` and `max_nonzero` are `NA`.
#' - **Distinct values** are exact, as [base::unique()] finds them: values
#'   that differ in any bit are distinct (`-0` and `0` are the same).
#'   Values are not rounded or converted; convert them first with
#'   [convert_to_datatype()] to get the values of a GeoTIFF of a given data
#'   type.
#' - **Cost**: linear in the number of stored values. If every stored value
#'   is 1 (a presence-only matrix), the statistics come from a count of the
#'   stored values in each row. Otherwise the stored values are put in row
#'   order once (an integer index as long as the stored values, by radix
#'   sort of their row indices) and each row's values are summarised in
#'   turn. The matrix is never made dense, and only one row's values are
#'   copied at a time.
#'
#' @return A data frame with one row per row of `rij`, in order, and the
#'   columns:
#'   - `name`: the row name (character);
#'   - `min`, `max` (double) and `n_values` (integer), over every column;
#'   - `n_nonzero` (integer), `total`, `min_nonzero`, `max_nonzero` (double)
#'     and `n_values_nonzero` (integer), over the non-zero values;
#'   - `values`: a list column holding, for each row with at most
#'     `max_values` distinct values, a double vector of them, zeros
#'     included, sorted increasing, and `NULL` for the other rows.
#'
#' @family rij
#' @seealso [convert_to_datatype()] to convert values to a raster data type
#'   first.
#' @export
#'
#' @examples
#' template <- system.file("extdata", "template.tif", package = "constechr")
#' rij <- read_rij_matrix(
#'   system.file("extdata", "rij.rds", package = "constechr"),
#'   template
#' )
#'
#' # One row per layer, over all 96 planning units, zeros included
#' stats <- rij_layer_stats(rij)
#' stats[, c("name", "min", "max", "n_values", "n_nonzero", "total")]
#' stats$values
#'
#' # Distinct values only for rows with at most 2 of them
#' rij_layer_stats(rij, max_values = 2)$values
rij_layer_stats <- function(rij, max_values = 5) {
  call <- environment()
  if (!inherits(rij, "dgCMatrix") || nrow(rij) > 0) {
    check_rij(rij, call)
  }
  check_max_values(max_values, call)
  counts <- rij_row_counts(rij)
  x <- rij@x
  presence_only <- length(x) > 0 && isTRUE(min(x) == 1 && max(x) == 1)
  stats <- if (presence_only) {
    rij_presence_stats(counts, ncol(rij), max_values)
  } else {
    rij_value_stats(rij, counts, max_values)
  }
  rij_layer_stats_table(rownames(rij), ncol(rij), stats)
}

#' Check the `max_values` argument of `rij_layer_stats()`
#'
#' @param max_values The value given.
#' @param call The environment that errors name.
#' @return `max_values`, invisibly; an error if it is not a single whole
#'   number, 0 or more, or `Inf`.
#' @noRd
check_max_values <- function(max_values, call) {
  ok <- assertthat::is.number(max_values) && !is.na(max_values) &&
    max_values >= 0 &&
    (is.infinite(max_values) || max_values == round(max_values))
  if (!ok) {
    given <- if (assertthat::is.number(max_values)) {
      "{.val {max_values}}"
    } else {
      "{.obj_type_friendly {max_values}}"
    }
    cli::cli_abort(
      paste0(
        "{.arg max_values} must be a single whole number, 0 or more, or ",
        "{.code Inf}, not ", given, "."
      ),
      call = call
    )
  }
  invisible(max_values)
}

#' Whether rows' distinct values are kept for the `values` column
#'
#' @param n_values_nonzero Each row's number of distinct non-zero values.
#' @param has_zero Whether any of each row's columns holds 0.
#' @param max_values The `max_values` argument.
#' @return A logical vector, one per row.
#' @noRd
keep_values <- function(n_values_nonzero, has_zero, max_values) {
  max_values > 0 & n_values_nonzero + has_zero <= max_values
}

#' Statistics of the rows of a presence-only rij matrix
#'
#' @param counts The number of stored values in each row, every one 1.
#' @param n_columns The matrix's number of columns.
#' @param max_values The `max_values` argument.
#' @return A list of per-row vectors: `n_nonzero`, `n_na`, `total`,
#'   `min_nonzero`, `max_nonzero` and `n_values_nonzero`, and `distinct`, a
#'   list holding each row's distinct non-zero values where they are kept
#'   for the `values` column (see `keep_values()`), else `NULL`.
#' @noRd
rij_presence_stats <- function(counts, n_columns, max_values) {
  has <- counts > 0
  keep <- keep_values(as.integer(has), n_columns - counts > 0, max_values)
  distinct <- vector("list", length(counts))
  distinct[keep] <- lapply(has[keep], function(h) if (h) 1 else numeric(0))
  list(
    n_nonzero = counts,
    n_na = integer(length(counts)),
    total = as.double(counts),
    min_nonzero = ifelse(has, 1, NA_real_),
    max_nonzero = ifelse(has, 1, NA_real_),
    n_values_nonzero = as.integer(has),
    distinct = distinct
  )
}

#' Statistics of the rows of an rij matrix, from its stored values
#'
#' Puts the stored values in row order with one radix sort of their row
#' indices, then summarises each row's values in turn, so only one row's
#' values are copied at a time.
#'
#' @param rij A `dgCMatrix`.
#' @param counts The number of stored values in each row.
#' @param max_values The `max_values` argument.
#' @return A list as `rij_presence_stats()` returns.
#' @noRd
rij_value_stats <- function(rij, counts, max_values) {
  n_rows <- length(counts)
  n_nonzero <- integer(n_rows)
  n_na <- integer(n_rows)
  total <- numeric(n_rows)
  min_nonzero <- rep(NA_real_, n_rows)
  max_nonzero <- rep(NA_real_, n_rows)
  n_values_nonzero <- integer(n_rows)
  distinct <- vector("list", n_rows)
  x <- rij@x
  in_row_order <- order(rij@i, method = "radix")
  end <- cumsum(as.double(counts))
  for (r in seq_len(n_rows)) {
    v <- numeric(0)
    if (counts[r] > 0) {
      v <- x[in_row_order[(end[r] - counts[r] + 1):end[r]]]
      missing <- is.na(v)
      n_na[r] <- sum(missing)
      v <- v[!missing & v != 0]
    }
    n_nonzero[r] <- length(v)
    if (length(v) > 0) {
      total[r] <- sum(v)
      min_nonzero[r] <- min(v)
      max_nonzero[r] <- max(v)
      v <- unique(v)
      n_values_nonzero[r] <- length(v)
    }
    has_zero <- ncol(rij) - n_nonzero[r] - n_na[r] > 0
    if (keep_values(n_values_nonzero[r], has_zero, max_values)) {
      distinct[r] <- list(v)
    }
  }
  list(
    n_nonzero = n_nonzero, n_na = n_na, total = total,
    min_nonzero = min_nonzero, max_nonzero = max_nonzero,
    n_values_nonzero = n_values_nonzero, distinct = distinct
  )
}

#' The table `rij_layer_stats()` returns
#'
#' @param names The row names of the rij matrix.
#' @param n_columns Its number of columns.
#' @param stats The list `rij_presence_stats()` or `rij_value_stats()`
#'   returns.
#' @return The data frame described in `rij_layer_stats()`.
#' @noRd
rij_layer_stats_table <- function(names, n_columns, stats) {
  has_zero <- n_columns - stats$n_nonzero - stats$n_na > 0
  any_nonzero <- stats$n_nonzero > 0
  zero <- ifelse(has_zero, 0, NA_real_)
  out <- data.frame(
    name = as.character(names),
    min = ifelse(
      any_nonzero, pmin(stats$min_nonzero, zero, na.rm = TRUE), 0
    ),
    max = ifelse(
      any_nonzero, pmax(stats$max_nonzero, zero, na.rm = TRUE), 0
    ),
    n_values = stats$n_values_nonzero + as.integer(has_zero),
    n_nonzero = stats$n_nonzero,
    total = stats$total,
    min_nonzero = stats$min_nonzero,
    max_nonzero = stats$max_nonzero,
    n_values_nonzero = stats$n_values_nonzero,
    stringsAsFactors = FALSE
  )
  values <- vector("list", length(names))
  keep <- which(!vapply(stats$distinct, is.null, logical(1)))
  values[keep] <- lapply(keep, function(r) {
    sort(c(if (has_zero[r]) 0, stats$distinct[[r]]))
  })
  out$values <- values
  out
}
