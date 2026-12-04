# extract_wtw_natdata_sparse() on the NAT_DATA-like fixture folder
# (fixture_natdata_dir(), see helper-fixtures.R).
#
# The fixture catalogue's theme layer cover.tif has the prefix T_, as does
# features.rds, whose feature "cover" would also be named T_cover; names
# must be unique across groups, so most tests use sparse_catalogue() (in
# helper-fixtures.R), where the theme layer's prefix is H_. Its active
# layers:
#
#   type    path            file          prefix  datatype  group
#   theme   themes/species  features.rds  T_      INT1U     features
#   theme   themes/habitat  cover.tif     H_      INT2U     theme_habitat
#   weight  themes/habitat  cover.tif     W_      FLT4S     weight_habitat
#
# Features (values by cell): sp_a 1 in 34 35 45 46 56; sp_b 1 in 91 92 93;
# cover 0.4 in 3, 1.6 in 45, 2.2 in 89 and 7.25 in 100. The template's 96
# cells with data are every cell but 1, 2, 11 and 12.

# The template's cells with data, the national planning units.
data_cells <- function() {
  setdiff(seq_len(100), c(1, 2, 11, 12))
}

# The files below `dir`, relative to it, with `/` between folders.
files_below <- function(dir) {
  sort(list.files(dir, recursive = TRUE))
}

# The rows of the group matrices in `rij_dir`, as a list named by feature
# of dense numeric vectors.
sparse_rows <- function(rij_dir) {
  table <- utils::read.csv(file.path(rij_dir, "layers.csv"))
  rows <- list()
  for (file in unique(table$file)) {
    m <- readRDS(file.path(rij_dir, file))
    for (r in seq_len(nrow(m))) {
      rows[[rownames(m)[r]]] <- as.numeric(m[r, ])
    }
  }
  rows
}

test_that("each value equals the standard format's GeoTIFF (parity)", {
  skip_if_not_installed("sf")
  skip_if_not_installed("prioritizr")
  natdata <- fixture_natdata_dir(sparse_catalogue())
  template <- fixture_template()
  for (aoi in c("inside", "edge", "straddle")) {
    project <- fixture_project(aoi)
    suppressMessages(extract_wtw_natdata(natdata, project, progress = NULL))
    table <- suppressMessages(
      extract_wtw_natdata_sparse(natdata, project, progress = NULL)
    )
    rij_dir <- file.path(project, "rij")
    cells <- readRDS(file.path(rij_dir, "pu_cells.rds"))
    rows <- sparse_rows(rij_dir)

    # The same features: one GeoTIFF per matrix row
    tifs <- file.path(table$subdir, table$metadata_file)
    expect_setequal(tifs, files_below(file.path(project, "tifs")))
    expect_identical(names(rows), table$name)

    # The same values in every planning unit
    xy <- terra::xyFromCell(template, cells)
    for (k in seq_len(nrow(table))) {
      r <- terra::rast(file.path(project, "tifs", tifs[k]))
      expected <- as.numeric(terra::extract(r, xy)[[1]])
      expect_identical(rows[[table$name[k]]], expected, label = tifs[k])
    }
  }
})

test_that("the planning units are those of the standard project", {
  skip_if_not_installed("sf")
  natdata <- fixture_natdata_dir(sparse_catalogue())
  layers <- read_natdata_metadata(natdata)[1, ]

  # The straddle AOI's cells with template data: 3 13 21 22 23
  project <- fixture_project("straddle")
  suppressMessages(extract_wtw_natdata_sparse(
    natdata, project,
    layers = layers, progress = NULL
  ))
  rij_dir <- file.path(project, "rij")
  expect_identical(
    readRDS(file.path(rij_dir, "pu_cells.rds")),
    c(3L, 13L, 21L, 22L, 23L)
  )

  # planning_units.tif: ids 1 to 5 in cell order on pu_1km.tif's grid, NA
  # elsewhere, INT4U, one band named pu
  path <- file.path(rij_dir, "planning_units.tif")
  r <- terra::rast(path)
  aoi_raster <- terra::rast(file.path(project, "aoi", "pu_1km.tif"))
  expect_true(terra::compareGeom(r, aoi_raster, stopOnError = FALSE))
  expect_identical(terra::datatype(r), "INT4U")
  expect_identical(names(r), "pu")
  ids <- as.numeric(file_values(path))
  expect_equal(which(!is.na(ids)), terra::cellFromXY(
    aoi_raster, terra::xyFromCell(fixture_template(), c(3, 13, 21, 22, 23))
  ))
  expect_identical(ids[!is.na(ids)], as.numeric(1:5))

  # Every matrix has one column per planning unit
  expect_identical(
    ncol(readRDS(file.path(rij_dir, "species", "features.rds"))),
    5L
  )
})

test_that("national inputs use every template cell, without subsets", {
  skip_if_not_installed("prioritizr")
  natdata <- fixture_natdata_dir(sparse_catalogue())
  project <- tempfile("project")
  table <- extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, progress = NULL
  )
  rij_dir <- file.path(project, "rij")

  # 96 planning units: every template cell with data, in cell order
  expect_identical(
    readRDS(file.path(rij_dir, "pu_cells.rds")),
    as.integer(data_cells())
  )
  path <- file.path(rij_dir, "planning_units.tif")
  expect_true(on_template_grid(terra::rast(path)))
  ids <- rep(NA_real_, 100)
  ids[data_cells()] <- 1:96
  expect_identical(as.numeric(file_values(path)), ids)

  # The .rds matrix is the file's matrix, every column and row (sp_b has
  # values nationally), converted to INT1U: cover's 0.4 1.6 2.2 7.25 become
  # 0 2 2 7, and 0 is not stored
  rij <- readRDS(file.path(rij_dir, "species", "features.rds"))
  expected <- convert_to_datatype(fixture_rij(), "INT1U")
  rownames(expected) <- c("T_sp_a", "T_sp_b", "T_cover")
  expect_identical(rij, expected)
  expect_identical(dim(rij), c(3L, 96L))
  cover <- numeric(96)
  cover[rij_columns(c(45, 89, 100))] <- c(2, 2, 7)
  expect_identical(as.numeric(rij["T_cover", ]), cover)

  # The GeoTIFF layers: 96 columns each; FLT4S keeps single precision
  weight <- readRDS(file.path(rij_dir, "weight_habitat.rds"))
  expect_identical(dim(weight), c(1L, 96L))
  w <- numeric(96)
  w[rij_columns(c(3, 45, 89, 100))] <- convert_to_datatype(
    c(0.4, 1.6, 2.2, 7.25), "FLT4S"
  )
  expect_identical(as.numeric(weight["W_cover", ]), w)
  theme <- readRDS(file.path(rij_dir, "theme_habitat.rds"))
  expect_identical(
    as.numeric(theme["H_cover", rij_columns(c(3, 45, 89, 100))]),
    c(0, 2, 2, 7)
  )
  expect_identical(
    table$name, c("T_sp_a", "T_sp_b", "T_cover", "H_cover", "W_cover")
  )

  # The same values as the standard format with every template cell as
  # its planning units
  standard <- tempfile("project")
  suppressMessages(extract_wtw_natdata(
    natdata, standard,
    aoi_raster = fixture_template(), progress = NULL
  ))
  rows <- sparse_rows(rij_dir)
  xy <- terra::xyFromCell(fixture_template(), data_cells())
  for (k in seq_len(nrow(table))) {
    tif <- file.path(standard, "tifs", table$subdir[k], table$metadata_file[k])
    expected <- as.numeric(terra::extract(terra::rast(tif), xy)[[1]])
    expect_identical(rows[[table$name[k]]], expected, label = tif)
  }
})

test_that("an AOI's GeoTIFF values equal the national read's", {
  skip_if_not_installed("sf")
  skip_if_not_installed("prioritizr")
  natdata <- fixture_natdata_dir(sparse_catalogue())
  layers <- read_natdata_metadata(natdata)[2:3, ]
  national <- tempfile("project")
  extract_wtw_natdata_sparse(
    natdata, national,
    aoi_raster = NULL, layers = layers, progress = NULL
  )
  for (aoi in c("inside", "edge", "straddle")) {
    project <- fixture_project(aoi)
    suppressMessages(extract_wtw_natdata_sparse(
      natdata, project,
      layers = layers, progress = NULL
    ))
    cells <- readRDS(file.path(project, "rij", "pu_cells.rds"))
    for (file in c("theme_habitat.rds", "weight_habitat.rds")) {
      expect_identical(
        readRDS(file.path(project, "rij", file)),
        readRDS(file.path(national, "rij", file))[, rij_columns(cells),
          drop = FALSE
        ],
        label = paste(aoi, file)
      )
    }
  }
})

test_that("conversion rounds, keeps emptied features and drops empty ones", {
  natdata <- fixture_natdata_dir(sparse_catalogue())
  # half: 0.5 in column 1 and 0.4 in column 2; low: 0.4 only; empty: no
  # values (a stored 0); big: 254, the largest INT1U value
  rij <- Matrix::sparseMatrix(
    i = c(1, 1, 2, 3, 4), j = c(1, 2, 3, 4, 5), x = c(0.5, 0.4, 0.4, 0, 254),
    dims = c(4, 96), dimnames = list(c("half", "low", "empty", "big"), NULL)
  )
  saveRDS(rij, file.path(natdata, "themes", "species", "features.rds"))
  layers <- read_natdata_metadata(natdata)[1, ]
  project <- tempfile("project")
  messages <- character()
  table <- withCallingHandlers(
    extract_wtw_natdata_sparse(
      natdata, project,
      aoi_raster = NULL, layers = layers, progress = NULL
    ),
    message = function(m) {
      messages <<- c(messages, conditionMessage(m))
      invokeRestart("muffleMessage")
    }
  )
  rij_dir <- file.path(project, "rij")
  x <- readRDS(file.path(rij_dir, "species", "features.rds"))

  # 0.5 becomes 1 and 0.4 becomes 0, not stored
  expect_identical(rownames(x), c("T_half", "T_low", "T_big"))
  expect_identical(Matrix::which(x["T_half", ] != 0), 1L)
  expect_identical(unname(x["T_half", 1]), 1)
  expect_identical(length(x@x), 2L)

  # low is kept with no values; its statistics are those of all zeros
  expect_identical(sum(x["T_low", ] != 0), 0L)
  low <- table[table$name == "T_low", ]
  expect_identical(low$max, 0)
  expect_identical(low$n_values, 1L)
  expect_identical(low$n_nonzero, 0L)
  expect_identical(low$values, list(0))

  # empty is dropped before conversion, named in a message and listed
  expect_match(messages, "empty", all = FALSE)
  dropped <- utils::read.csv(file.path(rij_dir, "dropped_layers.csv"))
  expect_identical(
    dropped,
    data.frame(
      group = "features", name = "T_empty",
      reason = "no values in the planning units"
    )
  )

  # round_int = FALSE cuts the decimals off: half and low are left empty
  table <- suppressMessages(extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, layers = layers, round_int = FALSE, progress = NULL
  ))
  x <- readRDS(file.path(rij_dir, "species", "features.rds"))
  expect_identical(rownames(x), c("T_half", "T_low", "T_big"))
  expect_identical(length(x@x), 1L)
  expect_identical(table$max, c(0, 0, 254))
})

test_that("a value the data type can't hold is an error", {
  natdata <- fixture_natdata_dir(sparse_catalogue())
  rij <- Matrix::sparseMatrix(
    i = c(1, 1, 1), j = 1:3, x = c(1, 255, 300),
    dims = c(1, 96), dimnames = list("over", NULL)
  )
  saveRDS(rij, file.path(natdata, "themes", "species", "features.rds"))
  layers <- read_natdata_metadata(natdata)[1, ]
  project <- tempfile("project")
  error <- expect_error(
    extract_wtw_natdata_sparse(
      natdata, project,
      aoi_raster = NULL, layers = layers, progress = NULL
    )
  )
  expect_match(conditionMessage(error), "layer 1 of 1")
  expect_match(conditionMessage(error), "features.rds")
  expect_match(
    conditionMessage(error$parent),
    "2 values of the layer can't be held by its data type"
  )
  expect_match(conditionMessage(error$parent), "0 to 254")
  expect_false(file.exists(file.path(project, "rij", "layers.csv")))

  # A wider type holds them
  layers$datatype <- "INT2U"
  table <- extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, layers = layers, progress = NULL
  )
  expect_identical(table$values, list(c(0, 1, 255, 300)))
})

test_that("names must be unique across groups", {
  skip_if_not_installed("prioritizr")
  # The fixture catalogue: features.rds's cover and cover.tif's theme layer
  # are both T_cover
  natdata <- fixture_natdata_dir()
  project <- tempfile("project")
  error <- expect_error(extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, progress = NULL
  ))
  expect_match(conditionMessage(error), "layer 2 of 3")
  expect_match(conditionMessage(error$parent), "T_cover")
  expect_match(conditionMessage(error$parent), "unique across groups")

  # Two GeoTIFF layers with one name: found before any layer is read
  layers <- read_natdata_metadata(natdata)
  layers$prefix[3] <- "T_"
  project <- tempfile("project")
  expect_snapshot(
    extract_wtw_natdata_sparse(
      natdata, project,
      aoi_raster = NULL, layers = layers[2:3, ], progress = NULL
    ),
    error = TRUE
  )
  expect_false(dir.exists(project))
})

test_that("files and tables are as specified", {
  skip_if_not_installed("sf")
  skip_if_not_installed("prioritizr")
  natdata <- fixture_natdata_dir(sparse_catalogue())
  # A second theme GeoTIFF in themes/habitat, and an include with no folder
  file.copy(
    file.path(natdata, "themes", "habitat", "cover.tif"),
    file.path(natdata, "themes", "habitat", "cover2.tif")
  )
  file.copy(
    file.path(natdata, "themes", "habitat", "cover.tif"),
    file.path(natdata, "retired.tif")
  )
  layers <- read_natdata_metadata(natdata)
  extra <- layers[c(2, 2), ]
  extra$file <- file.path(
    natdata, c("themes/habitat/cover2.tif", "retired.tif")
  )
  extra$type <- c("theme", "include")
  extra$subdir <- c("themes/habitat", "")
  extra$prefix <- c("H_", "I_")
  extra$datatype <- c("INT2U", "INT1U")
  extra$product_id <- c(5L, 6L)
  layers <- rbind(layers[1:2, ], extra[1, ], layers[3, ], extra[2, ])

  project <- fixture_project("inside")
  table <- suppressMessages(extract_wtw_natdata_sparse(
    natdata, project,
    layers = layers, progress = NULL
  ))
  rij_dir <- file.path(project, "rij")
  expect_identical(
    files_below(rij_dir),
    c(
      "dropped_layers.csv", "include.rds", "layers.csv", "planning_units.tif",
      "pu_cells.rds", "species/features.rds", "theme_habitat.rds",
      "weight_habitat.rds"
    )
  )

  # One matrix per group, its layers' features in the order of layers
  theme <- readRDS(file.path(rij_dir, "theme_habitat.rds"))
  expect_s4_class(theme, "dgCMatrix")
  expect_identical(rownames(theme), c("H_cover", "H_cover2"))
  expect_null(colnames(theme))

  # The layer table: known answers for the inside AOI (cells 34 35 36 44 45
  # 46 54 55 56); sp_b is dropped, cover is 1.6 in cell 45
  expect_identical(
    names(table),
    c(
      "group", "file", "row", "name", "metadata_file", "subdir",
      "product_id", "type", "datatype", "min", "max", "n_values",
      "n_nonzero", "total", "min_nonzero", "max_nonzero",
      "n_values_nonzero", "values"
    )
  )
  expect_identical(
    table$group,
    c(
      "features", "features", "theme_habitat", "theme_habitat",
      "weight_habitat", "include"
    )
  )
  expect_identical(
    table$file,
    c(
      "species/features.rds", "species/features.rds", "theme_habitat.rds",
      "theme_habitat.rds", "weight_habitat.rds", "include.rds"
    )
  )
  expect_identical(table$row, c(1L, 2L, 1L, 2L, 1L, 1L))
  expect_identical(
    table$name,
    c("T_sp_a", "T_cover", "H_cover", "H_cover2", "W_cover", "I_retired")
  )
  expect_identical(table$metadata_file, paste0(table$name, ".tif"))
  expect_identical(
    table$subdir,
    c(
      "themes/species", "themes/species", "themes/habitat",
      "themes/habitat", "themes/habitat", ""
    )
  )
  expect_identical(table$product_id, c(1L, 1L, 2L, 5L, 3L, 6L))
  expect_identical(
    table$type,
    c("theme", "theme", "theme", "theme", "weight", "include")
  )
  expect_identical(
    table$datatype,
    c("INT1U", "INT1U", "INT2U", "INT2U", "FLT4S", "INT1U")
  )
  single_16 <- convert_to_datatype(1.6, "FLT4S")
  expect_identical(table$max, c(1, 2, 2, 2, single_16, 2))
  expect_identical(table$n_nonzero, c(5L, 1L, 1L, 1L, 1L, 1L))
  expect_identical(table$n_values, c(2L, 2L, 2L, 2L, 2L, 2L))
  expect_identical(table$values[[5]], c(0, single_16))

  # dropped_layers.csv lists sp_b
  expect_identical(
    utils::read.csv(file.path(rij_dir, "dropped_layers.csv")),
    data.frame(
      group = "features", name = "T_sp_b",
      reason = "no values in the planning units"
    )
  )
})

test_that("wtw-data-prep2's steps 04 and 05 read layers.csv back exactly", {
  skip_if_not_installed("prioritizr")
  # wtw-data-prep2 (sparse-data-exports) reads rij/layers.csv with
  # read.csv(path, stringsAsFactors = FALSE, na.strings = ""), using
  # metadata_file, subdir, product_id, n_values and max in step 04 and
  # values (as character) and n_values in step 05, whose manual legend check
  # compares the values with identical()
  natdata <- fixture_natdata_dir(sparse_catalogue())
  project <- tempfile("project")
  table <- extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, progress = NULL
  )
  path <- file.path(project, "rij", "layers.csv")
  x <- utils::read.csv(path, stringsAsFactors = FALSE, na.strings = "")
  for (column in c("metadata_file", "subdir", "product_id", "n_values")) {
    expect_identical(x[[column]], table[[column]], label = column)
  }
  for (column in c("min", "max", "total", "min_nonzero", "max_nonzero")) {
    expect_identical(as.numeric(x[[column]]), table[[column]], label = column)
  }
  values <- utils::read.csv(
    path,
    stringsAsFactors = FALSE, na.strings = "",
    colClasses = c(values = "character")
  )$values
  for (k in seq_len(nrow(x))) {
    parsed <- if (is.na(values[k])) {
      NULL
    } else {
      as.numeric(strsplit(values[k], ",", fixed = TRUE)[[1]])
    }
    expect_identical(parsed, table$values[[k]], label = x$name[k])
  }
  # W_cover's FLT4S values, such as 0.4000000059604645, survive
  expect_identical(
    table$values[[5]],
    c(0, convert_to_datatype(c(0.4, 1.6, 2.2, 7.25), "FLT4S"))
  )

  # max_values sets which layers have values; Inf gives every layer's
  table <- extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, max_values = 2, progress = NULL
  )
  expect_identical(lengths(table$values), c(2L, 2L, 0L, 0L, 0L))
  x <- utils::read.csv(path, stringsAsFactors = FALSE, na.strings = "")
  expect_identical(is.na(x$values), c(FALSE, FALSE, TRUE, TRUE, TRUE))
})

test_that("exact_numbers() writes doubles that read back identical", {
  set.seed(162)
  x <- c(
    runif(1000) * 10^sample(-10:10, 1000, TRUE),
    convert_to_datatype(runif(1000) * 1000, "FLT4S"),
    0.1, 0.2, 1 / 3, 1, 0, -2.5, 1e300, Inf, -Inf, NA, NaN
  )
  text <- exact_numbers(x)
  expect_identical(as.numeric(text[!is.na(x)]), x[!is.na(x)])
  expect_identical(is.na(text), is.na(x))
  # The fewest digits: 15 where they are enough
  expect_identical(
    exact_numbers(c(0.1, 1, 2.5, 0.4000000059604645, 1e300)),
    c("0.1", "1", "2.5", "0.4000000059604645", "1e+300")
  )
})

test_that("a group with no features left is not written", {
  skip_if_not_installed("sf")
  skip_if_not_installed("prioritizr")
  natdata <- fixture_natdata_dir(sparse_catalogue())
  # The single AOI (cell 77): no feature has values there
  project <- fixture_project("single")
  messages <- character()
  table <- withCallingHandlers(
    extract_wtw_natdata_sparse(natdata, project, progress = NULL),
    message = function(m) {
      messages <<- c(messages, conditionMessage(m))
      invokeRestart("muffleMessage")
    }
  )
  expect_identical(nrow(table), 0L)
  expect_identical(
    files_below(file.path(project, "rij")),
    c("dropped_layers.csv", "layers.csv", "planning_units.tif", "pu_cells.rds")
  )
  expect_match(messages, "Skipped", all = FALSE)
  dropped <- utils::read.csv(
    file.path(project, "rij", "dropped_layers.csv")
  )
  expect_identical(
    dropped$name,
    c("T_sp_a", "T_sp_b", "T_cover", "H_cover", "W_cover")
  )
  x <- utils::read.csv(file.path(project, "rij", "layers.csv"))
  expect_identical(names(x), names(table))
})

test_that("progress reports each layer, by default with a message", {
  skip_if_not_installed("prioritizr")
  natdata <- fixture_natdata_dir(sparse_catalogue())
  project <- tempfile("project")
  messages <- character()
  withCallingHandlers(
    extract_wtw_natdata_sparse(natdata, project, aoi_raster = NULL),
    message = function(m) {
      messages <<- c(messages, conditionMessage(m))
      invokeRestart("muffleMessage")
    }
  )
  expect_identical(
    trimws(messages),
    c(
      "Layer 1 of 3: features.rds", "Layer 2 of 3: cover.tif",
      "Layer 3 of 3: cover.tif"
    )
  )
  calls <- list()
  extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL,
    progress = function(i, n, layer) {
      calls[[length(calls) + 1]] <<- list(i, n, basename(layer))
    }
  )
  expect_equal(
    calls,
    list(
      list(1, 3, "features.rds"), list(2, 3, "cover.tif"),
      list(3, 3, "cover.tif")
    )
  )
})

test_that("overwrite replaces files, or stops before reading a layer", {
  natdata <- fixture_natdata_dir(sparse_catalogue())
  layers <- read_natdata_metadata(natdata)[1, ]
  project <- tempfile("project")
  extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, layers = layers, progress = NULL
  )
  rij_dir <- file.path(project, "rij")
  before <- file.info(file.path(rij_dir, files_below(rij_dir)))$mtime

  # FALSE: an error naming the files that exist; nothing is read or written
  calls <- 0
  expect_snapshot(
    extract_wtw_natdata_sparse(
      natdata, project,
      aoi_raster = NULL, layers = layers, overwrite = FALSE,
      progress = function(...) calls <<- calls + 1
    ),
    error = TRUE,
    transform = function(x) gsub("'[^']*project[^']*'", "'<path>'", x)
  )
  expect_identical(calls, 0)
  expect_identical(
    file.info(file.path(rij_dir, files_below(rij_dir)))$mtime,
    before
  )

  # FALSE into a new rij_dir works
  extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, layers = layers, rij_dir = "other/rij",
    overwrite = FALSE, progress = NULL
  )
  expect_identical(
    files_below(file.path(project, "other", "rij")),
    files_below(rij_dir)
  )

  # TRUE (the default) replaces them
  layers$prefix <- "S_"
  table <- extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, layers = layers, progress = NULL
  )
  expect_identical(
    rownames(readRDS(file.path(rij_dir, "species", "features.rds"))),
    c("S_sp_a", "S_sp_b", "S_cover")
  )
  expect_identical(
    utils::read.csv(file.path(rij_dir, "layers.csv"))$name,
    c("S_sp_a", "S_sp_b", "S_cover")
  )
})

test_that("extract_wtw_natdata_sparse() works on the example NAT_DATA folder", {
  skip_if_not_installed("sf")
  skip_if_not_installed("prioritizr")
  natdata <- system.file("extdata", "natdata", package = "constechr")
  layers <- read_natdata_metadata(natdata)
  keep <- layers$type == "weight" | layers$file_name == "features.rds"
  layers <- layers[keep, ]
  project <- tempfile("project")
  create_wtw_planning_units(
    system.file("extdata", "aoi.gpkg", package = "constechr"),
    natdata, project
  )
  table <- suppressMessages(extract_wtw_natdata_sparse(
    natdata, project,
    layers = layers, progress = NULL
  ))
  expect_identical(table$name, c("T_sp_a", "T_cover", "W_cover"))
  expect_identical(
    readRDS(file.path(project, "rij", "pu_cells.rds")),
    c(34L, 35L, 36L, 44L, 45L, 46L, 54L, 55L, 56L)
  )
})

test_that("extract_wtw_natdata_sparse() gives clear errors", {
  natdata <- fixture_natdata_dir(sparse_catalogue())
  layers <- read_natdata_metadata(natdata)
  rds <- layers[1, ]
  project <- tempfile("project")
  run <- function(...) {
    args <- list(...)
    defaults <- list(
      natdata_dir = natdata, project_dir = project, aoi_raster = NULL,
      layers = rds, progress = NULL
    )
    defaults[names(args)] <- args
    do.call(extract_wtw_natdata_sparse, defaults)
  }
  expect_snapshot(error = TRUE, {
    run(natdata_dir = 1)
    run(project_dir = c("a", "b"))
    run(rij_dir = "/abs/rij")
    run(round_int = NA)
    run(max_values = -1)
    run(overwrite = "yes")
    run(progress = "yes")
    run(aoi_raster = "no_such_pu.tif")
    run(layers = "features.rds")
    run(template_file = "")
  })

  # Layer checks, before anything is written
  no_type <- rds
  no_type$datatype <- NA
  expect_error(run(layers = no_type), "needs a data type")
  bad_type <- rds
  bad_type$datatype <- "INT3U"
  expect_snapshot(run(layers = bad_type), error = TRUE)
  bad_prefix <- rds
  bad_prefix$prefix <- "T:"
  expect_snapshot(run(layers = bad_prefix), error = TRUE)
  twice <- rds[c(1, 1), ]
  twice$prefix <- c("A_", "B_")
  error <- expect_error(run(layers = twice))
  expect_match(conditionMessage(error), "Repeated")
  expect_match(conditionMessage(error), "features.rds")
  expect_false(dir.exists(project))
})

test_that("GeoTIFF layers need a type and a grid; AOIs need planning units", {
  skip_if_not_installed("sf")
  skip_if_not_installed("prioritizr")
  natdata <- fixture_natdata_dir(sparse_catalogue())
  layers <- read_natdata_metadata(natdata)
  project <- tempfile("project")

  # A GeoTIFF layer without a type
  no_type <- layers[2, ]
  no_type$type <- ""
  error <- expect_error(extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, layers = no_type, progress = NULL
  ))
  expect_match(conditionMessage(error), "needs a type")

  # A GeoTIFF layer without a datatype takes its file's stored type, FLT4S
  no_datatype <- layers[2, ]
  no_datatype$datatype <- NA
  table <- extract_wtw_natdata_sparse(
    natdata, project,
    aoi_raster = NULL, layers = no_datatype, progress = NULL
  )
  expect_identical(table$datatype, "FLT4S")
  expect_identical(table$max, convert_to_datatype(7.25, "FLT4S"))

  # An AOI raster whose cells are all where the template is NA has no
  # planning units
  aoi_raster <- terra::rast(fixture_template())
  aoi_raster[fixture_na_cells()] <- 1
  empty <- tempfile("project")
  error <- expect_error(extract_wtw_natdata_sparse(
    natdata, empty,
    aoi_raster = aoi_raster, layers = layers[1, ], progress = NULL
  ))
  expect_match(conditionMessage(error), "no planning units")
  expect_false(dir.exists(empty))
})
