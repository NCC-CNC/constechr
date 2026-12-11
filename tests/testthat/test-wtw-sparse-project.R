# write_wtw_sparse_project(), the sparse format's step 05, on hand-built
# step 03 folders (sparse_rij_dir() below), and chained after
# extract_wtw_natdata_sparse() on the NAT_DATA-like fixture folder for
# parity with the standard format.
#
# wtw-data-prep2's sparse step 05 (`build_wtw_sparse()` in R/05_wtw.R, its
# tests in tests/testthat/test-sparse.R) calls write_wtw_sparse_project()
# with `rij_dir = "rij"` and `output_dir = "wtw"`, and relies on (ADR 0029):
# layers.csv's `file` column (relative to `wtw/`) listing matrices that
# rbind() into every layer; its `name`, `metadata_file`, `type` and a
# numeric `goal` (NA where the metadata's Goal is empty,
# rounded to 7 decimal places as its -configs.yaml holds goals);
# pu_cells.rds as an integer vector; planning_units.tif; boundary.rds in
# metres (1 km cells: perimeters 4000, shared edges 1000); and
# dropped_layers.csv's `name`, including step 03's drops.
#
# The hand-built step 03 folder: a 2 x 3 grid of 1 km cells in a
# projected CRS in metres, cell 3 not a planning unit, so planning units 1
# to 5 are cells 1 2 4 5 6; neighbours 1-2, 1-3, 2-4, 3-4 and 4-5. Its
# layers, by group, with values by planning unit:
#
#   features: species/features.rds, INT1U
#     T_sp.a  theme    1 0 0 1 1
#     T_sp_b  theme    0 0 0 0 0      emptied by conversion: dropped
#     T_sp_c  theme    2 1 0 0 0
#   weight_carbon: FLT4S
#     W_carbon  weight  -1 0 2.5 4 0  clamped to 0 0 2.5 4 0
#     W_neg     weight  -1 -2 0 0 0   sums to -3: kept, emptied by the clamp
#     W_sum0    weight   1 -1 0 0 0   sums to 0: dropped
#   include_pa: FLT4S
#     I_pa  include  0.25 0.5 0.75 1 3   classified to 0 0 1 1 1
#   exclude_urban: FLT4S
#     E_low  exclude  0.5 0.25 0 0 0     classified to nothing: kept, empty
#
# Step 03 dropped one feature, T_sp_d. sparse_metadata() lists the layers
# in another order: T_sp_c before T_sp.a.

# The 2 x 3 planning-unit grid in `crs` (by default Statistics Canada
# Lambert, in metres), `res` units per cell.
sparse_pu_grid <- function(crs = "EPSG:3347", res = 1000) {
  x <- terra::rast(
    nrows = 2, ncols = 3, xmin = 0, xmax = 3 * res, ymin = 0,
    ymax = 2 * res, crs = crs
  )
  terra::values(x) <- c(1, 2, NA, 3, 4, 5)
  names(x) <- "pu"
  x
}

# The layers of the hand-built step 03 folder, as a list of groups.
sparse_groups <- function() {
  m <- function(...) {
    rows <- list(...)
    x <- do.call(rbind, rows)
    rownames(x) <- names(rows)
    Matrix::drop0(methods::as(x, "CsparseMatrix"))
  }
  list(
    features = list(
      file = "species/features.rds", subdir = "themes/species",
      type = "theme", datatype = "INT1U",
      rij = m(
        T_sp.a = c(1, 0, 0, 1, 1), T_sp_b = c(0, 0, 0, 0, 0),
        T_sp_c = c(2, 1, 0, 0, 0)
      )
    ),
    weight_carbon = list(
      file = "weight_carbon.rds", subdir = "weights/carbon",
      type = "weight", datatype = "FLT4S",
      rij = m(
        W_carbon = c(-1, 0, 2.5, 4, 0), W_neg = c(-1, -2, 0, 0, 0),
        W_sum0 = c(1, -1, 0, 0, 0)
      )
    ),
    include_pa = list(
      file = "include_pa.rds", subdir = "includes/pa", type = "include",
      datatype = "FLT4S", rij = m(I_pa = c(0.25, 0.5, 0.75, 1, 3))
    ),
    exclude_urban = list(
      file = "exclude_urban.rds", subdir = "excludes/urban",
      type = "exclude", datatype = "FLT4S",
      rij = m(E_low = c(0.5, 0.25, 0, 0, 0))
    )
  )
}

# Writes a step 03 folder as extract_wtw_natdata_sparse() does, to
# `<project>/rij`, from `groups` on `grid`. Returns `project`.
sparse_rij_dir <- function(project = tempfile("project"),
                           groups = sparse_groups(),
                           grid = sparse_pu_grid()) {
  rij_dir <- file.path(project, "rij")
  dir.create(file.path(rij_dir, "species"), recursive = TRUE)
  terra::writeRaster(
    grid, file.path(rij_dir, "planning_units.tif"),
    datatype = "INT4U"
  )
  saveRDS(c(1L, 2L, 4L, 5L, 6L), file.path(rij_dir, "pu_cells.rds"))
  tables <- lapply(names(groups), function(g) {
    x <- groups[[g]]
    saveRDS(x$rij, file.path(rij_dir, x$file))
    stats <- rij_layer_stats(x$rij)
    n <- nrow(x$rij)
    cbind(
      data.frame(
        group = g, file = x$file, row = seq_len(n), name = rownames(x$rij),
        metadata_file = paste0(rownames(x$rij), ".tif"), subdir = x$subdir,
        product_id = NA, type = x$type, datatype = x$datatype
      ),
      stats[names(stats) != "name"]
    )
  })
  write_sparse_csv(do.call(rbind, tables), file.path(rij_dir, "layers.csv"))
  write_sparse_csv(
    data.frame(
      group = "features", name = "T_sp_d",
      reason = "no values in the planning units"
    ),
    file.path(rij_dir, "dropped_layers.csv")
  )
  project
}

# WTW metadata for the hand-built layers, as wtw_layer_metadata() returns
# it: character columns, T_sp_c before T_sp.a.
sparse_metadata <- function() {
  files <- c(
    "T_sp_c", "T_sp.a", "T_sp_b", "W_carbon", "W_neg", "W_sum0", "I_pa",
    "E_low"
  )
  type <- c(rep("theme", 3), rep("weight", 3), "include", "exclude")
  data.frame(
    Type = type,
    Theme = ifelse(type == "theme", "Species", ""),
    File = paste0(files, ".tif"),
    Name = paste("Layer", files),
    Legend = "continuous",
    Values = "",
    Color = "viridis",
    Labels = "",
    Unit = "km2",
    Provenance = "national",
    Visible = "FALSE",
    Hidden = "FALSE",
    Downloadable = "TRUE",
    Goal = c("0.5", "0.25", "1", "", "", "", "", ""),
    stringsAsFactors = FALSE
  )
}

# The final matrices of a sparse project, bound into one, as wtw-data-prep2
# reads them.
read_sparse_project <- function(wtw_dir) {
  layers <- utils::read.csv(file.path(wtw_dir, "layers.csv"))
  do.call(rbind, lapply(file.path(wtw_dir, unique(layers$file)), readRDS))
}

# Runs write_wtw_sparse_project() on a new hand-built project, warnings
# muffled. Returns the project folder.
run_sparse_project <- function(metadata = NULL, ...) {
  if (is.null(metadata)) {
    metadata <- sparse_metadata()
  }
  project <- sparse_rij_dir(...)
  suppressWarnings(write_wtw_sparse_project(project, metadata))
  project
}

test_that("step 05's rules give the expected values (known answer)", {
  skip_if_not_installed("prioritizr")
  project <- sparse_rij_dir()
  expect_warning(
    table <- write_wtw_sparse_project(project, sparse_metadata()),
    "Dropped 2 layers whose values sum to 0"
  )
  wtw_dir <- file.path(project, "wtw")
  x <- read_sparse_project(wtw_dir)
  expect_s4_class(x, "dgCMatrix")
  expected <- rbind(
    T_sp_c = c(2, 1, 0, 0, 0),
    T_sp_a = c(1, 0, 0, 1, 1),
    W_carbon = c(0, 0, 2.5, 4, 0),
    W_neg = c(0, 0, 0, 0, 0),
    I_pa = c(0, 0, 1, 1, 1),
    E_low = c(0, 0, 0, 0, 0)
  )
  expect_identical(rownames(x), rownames(expected))
  expect_identical(unname(as.matrix(x)), unname(expected))
  # No stored zeros; emptied layers kept
  expect_false(any(x@x == 0))
  expect_identical(table$name, rownames(expected))
  expect_identical(table$n_pu, c(2L, 3L, 2L, 0L, 3L, 0L))
})

test_that("includes and excludes are classified as terra::classify()", {
  skip_if_not_installed("prioritizr")
  # Step 05's classification of the standard format's rasters, pinned on
  # values at and around 0.5 (closed on the right)
  values <- c(-Inf, -1, 0.25, 0.5, 0.5000001, 0.75, 1, 3, Inf)
  r <- terra::rast(nrows = 1, ncols = length(values), vals = values)
  expected <- terra::values(terra::classify(
    r, matrix(c(-Inf, 0.5, 0, 0.5, Inf, 1), ncol = 3, byrow = TRUE)
  ))[, 1]
  expect_identical(expected, c(-Inf, 0, 0, 0, 1, 1, 1, 1, 1))

  # I_pc holds Inf and -Inf: its sum is NaN, but step 05 keeps it, as its
  # terra::global(na.rm = TRUE) sum is not 0
  i_pc <- c(1, 9, 7, 3, 4)
  sums <- terra::global(
    terra::rast(nrows = 1, ncols = 5, vals = values[i_pc]), "sum",
    na.rm = TRUE
  )$sum
  expect_false(is.na(sums))
  expect_true(sums != 0)
  groups <- sparse_groups()
  groups$include_pa$rij <- methods::as(
    Matrix::Matrix(
      rbind(
        I_pa = values[2:6], I_pb = values[c(1, 7, 8, 4, 3)],
        I_pc = values[i_pc]
      ),
      sparse = TRUE
    ),
    "generalMatrix"
  )
  extra <- sparse_metadata()[c(7, 7), ]
  extra$File <- c("I_pb.tif", "I_pc.tif")
  project <- sparse_rij_dir(groups = groups)
  suppressWarnings(
    write_wtw_sparse_project(project, rbind(sparse_metadata(), extra))
  )
  x <- read_sparse_project(file.path(project, "wtw"))
  expect_identical(
    c(
      as.numeric(x["I_pa", ]), as.numeric(x["I_pb", ]),
      as.numeric(x["I_pc", ])
    ),
    expected[c(2:6, 1, 7, 8, 4, 3, i_pc)]
  )

  # Weights are clamped as terra::clamp(lower = 0)
  clamped <- terra::values(terra::clamp(r, lower = 0))[, 1]
  groups <- sparse_groups()
  groups$weight_carbon$rij <- methods::as(
    Matrix::Matrix(rbind(W_carbon = values[1:5], W_neg = values[5:9]),
      sparse = TRUE
    ),
    "generalMatrix"
  )
  project <- run_sparse_project(
    metadata = sparse_metadata()[-6, ], groups = groups
  )
  x <- read_sparse_project(file.path(project, "wtw"))
  expect_identical(as.numeric(x["W_carbon", ]), clamped[1:5])
  expect_identical(as.numeric(x["W_neg", ]), clamped[5:9])
})

test_that("files and tables are as specified (wtw-data-prep2)", {
  skip_if_not_installed("prioritizr")
  project <- run_sparse_project()
  wtw_dir <- file.path(project, "wtw")
  expect_setequal(
    list.files(wtw_dir, recursive = TRUE),
    c(
      "boundary.rds", "dropped_layers.csv", "exclude_urban.rds",
      "include_pa.rds", "layers.csv", "planning_units.tif", "pu_cells.rds",
      "species/features.rds", "weight_carbon.rds"
    )
  )

  layers <- utils::read.csv(file.path(wtw_dir, "layers.csv"))
  expect_identical(
    names(layers),
    c(
      "group", "file", "row", "name", "type", "theme", "goal",
      "metadata_file", "n_pu", "total", "min_nonzero", "max", "n_values"
    )
  )
  expect_identical(
    layers[c("group", "row", "name", "type", "goal")],
    data.frame(
      group = c(
        "features", "features", "weight_carbon", "weight_carbon",
        "include_pa", "exclude_urban"
      ),
      row = c(1L, 2L, 1L, 2L, 1L, 1L),
      name = c("T_sp_c", "T_sp_a", "W_carbon", "W_neg", "I_pa", "E_low"),
      type = c("theme", "theme", "weight", "weight", "include", "exclude"),
      goal = c(0.5, 0.25, NA, NA, NA, NA)
    )
  )
  expect_identical(
    layers$file,
    c(
      "species/features.rds", "species/features.rds", "weight_carbon.rds",
      "weight_carbon.rds", "include_pa.rds", "exclude_urban.rds"
    )
  )
  expect_identical(
    layers$metadata_file,
    c(
      "T_sp_c.tif", "T_sp.a.tif", "W_carbon.tif", "W_neg.tif", "I_pa.tif",
      "E_low.tif"
    )
  )
  expect_identical(layers$total, c(3, 3, 6.5, 0, 3, 0))
  expect_identical(layers$min_nonzero, c(1, 1, 2.5, NA, 1, NA))
  expect_identical(layers$max, c(2L, 1L, 4L, 0L, 1L, 0L))
  expect_identical(layers$n_values, c(3L, 2L, 3L, 1L, 2L, 1L))
  expect_identical(layers$theme, c("Species", "Species", "", "", "", ""))

  # Each row of layers.csv is its matrix's row
  x <- read_sparse_project(wtw_dir)
  expect_identical(rownames(x), layers$name)

  dropped <- utils::read.csv(file.path(wtw_dir, "dropped_layers.csv"))
  expect_identical(
    dropped,
    data.frame(
      group = c("features", "features", "weight_carbon"),
      name = c("T_sp_d", "T_sp_b", "W_sum0"),
      reason = c(
        "no values in the planning units",
        "no values after conversion to INT1U", "values sum to 0"
      )
    )
  )

  # Planning units copied from rij/
  expect_identical(
    readRDS(file.path(wtw_dir, "pu_cells.rds")), c(1L, 2L, 4L, 5L, 6L)
  )
  expect_identical(
    file_values(file.path(wtw_dir, "planning_units.tif")),
    c(1L, 2L, NA, 3L, 4L, 5L)
  )
})

test_that("the returned table is layers.csv", {
  skip_if_not_installed("prioritizr")
  project <- sparse_rij_dir()
  table <- suppressWarnings(
    write_wtw_sparse_project(project, sparse_metadata())
  )
  layers <- utils::read.csv(
    file.path(project, "wtw", "layers.csv"),
    colClasses = c(
      theme = "character", max = "numeric"
    ),
    na.strings = ""
  )
  expect_identical(table, layers)
})

test_that("the boundary is in metres, by planning unit (known answer)", {
  skip_if_not_installed("prioritizr")
  project <- run_sparse_project()
  bm <- readRDS(file.path(project, "wtw", "boundary.rds"))
  expect_s4_class(bm, "dsCMatrix")
  # As boundary.csv.gz of wtw-data-prep2's standard step 05 for the same
  # cells: perimeters 4000 m, shared edges 1000 m
  expected <- diag(4000, 5)
  for (e in list(c(1, 2), c(1, 3), c(2, 4), c(3, 4), c(4, 5))) {
    expected[e[1], e[2]] <- expected[e[2], e[1]] <- 1000
  }
  expect_identical(unname(as.matrix(bm)), expected)
})

test_that("the boundary is converted from CRS units to metres", {
  skip_if_not_installed("prioritizr")
  # NAD83 / New York Long Island in US survey feet, 1000 ft cells
  grid <- sparse_pu_grid(crs = "EPSG:2263", res = 1000)
  project <- run_sparse_project(grid = grid)
  bm <- readRDS(file.path(project, "wtw", "boundary.rds"))
  cells <- c(1, 2, 4, 5, 6)
  expected <- prioritizr::boundary_matrix(grid)[cells, cells] *
    terra::linearUnits(grid)
  expect_identical(as.matrix(bm), as.matrix(expected))
  expect_equal(bm[1, 1], 4000 * 1200 / 3937)
  expect_equal(bm[1, 2], 1000 * 1200 / 3937)
})

test_that("the boundary of a lat/long grid is geodesic", {
  grid <- terra::rast(
    nrows = 2, ncols = 3, xmin = -100, xmax = -99.25, ymin = 49.75,
    ymax = 50.25, crs = "EPSG:4326", vals = c(1, 2, NA, 3, 4, 5)
  )
  project <- run_sparse_project(grid = grid)
  bm <- readRDS(file.path(project, "wtw", "boundary.rds"))
  cells <- c(1, 2, 4, 5, 6)
  expect_identical(
    as.matrix(bm), as.matrix(geodesic_boundary_matrix(grid)[cells, cells])
  )
  # About 17.9 km top and bottom edges, 27.8 km sides
  expect_equal(bm[1, 2], 27799, tolerance = 1e-3)
})

test_that("edited metadata carries through", {
  skip_if_not_installed("prioritizr")
  metadata <- sparse_metadata()
  metadata$Goal[metadata$File == "T_sp_c.tif"] <- "0.75"
  metadata$Theme[metadata$File == "T_sp_c.tif"] <- "Edited theme"
  # A theme turned into a weight: clamped, not renamed
  metadata$Type[metadata$File == "T_sp.a.tif"] <- "weight"
  project <- run_sparse_project(metadata = metadata)
  layers <- utils::read.csv(file.path(project, "wtw", "layers.csv"))
  row <- layers[layers$metadata_file == "T_sp_c.tif", ]
  expect_identical(row$goal, 0.75)
  expect_identical(row$theme, "Edited theme")
  expect_true("T_sp.a" %in% layers$name)
  expect_identical(layers$type[layers$name == "T_sp.a"], "weight")
  expect_identical(
    layers$type[layers$group == "features"], c("theme", "weight")
  )
})

test_that("a rule applies to its rows only, whichever rows take it", {
  rij <- Matrix::sparseMatrix(
    i = c(1, 2, 1, 2, 2), j = c(1, 1, 2, 2, 3), x = c(-1, -2, 3, NA, -4),
    dims = c(2, 3)
  )
  clamp <- function(v) ifelse(!is.na(v) & v < 0, 0, v)
  expect_identical(sparse_apply_rule(rij, c(FALSE, FALSE), clamp), rij)
  expect_identical(
    sparse_apply_rule(rij, c(TRUE, TRUE), clamp)@x, c(0, 0, 3, NA, 0)
  )
  expect_identical(
    sparse_apply_rule(rij, c(FALSE, TRUE), clamp)@x, c(-1, 0, 3, NA, 0)
  )
  expect_identical(
    sparse_apply_rule(rij, c(TRUE, FALSE), clamp)@x, c(0, -2, 3, NA, -4)
  )
})

test_that("goals are rounded to goal_decimals (known answer)", {
  skip_if_not_installed("prioritizr")
  metadata <- sparse_metadata()
  goals <- c(0.588198337575679, 0.0617862704675645)
  metadata$Goal[1:2] <- format(goals, digits = 15)
  goal_of <- function(goal_decimals) {
    project <- sparse_rij_dir()
    table <- suppressWarnings(write_wtw_sparse_project(
      project, metadata,
      goal_decimals = goal_decimals
    ))
    layers <- utils::read.csv(
      file.path(project, "wtw", "layers.csv"),
      colClasses = c(goal = "numeric")
    )
    expect_identical(layers$goal, table$goal)
    layers$goal[match(c("T_sp_c", "T_sp_a"), layers$name)]
  }
  full <- as.numeric(format(goals, digits = 15))

  # The default: 7 decimal places, as the standard project's config
  expect_identical(goal_of(7), c(0.5881983, 0.0617863))
  expect_identical(goal_of(3), c(0.588, 0.062))
  expect_identical(goal_of(0), c(1, 0))
  expect_identical(goal_of(NULL), full)
  expect_identical(goal_of(Inf), full)
})

test_that("goal_decimals = 7 matches yaml::write_yaml() (wtw-data-prep2)", {
  # The standard project's -configs.yaml holds goals as yaml::write_yaml()
  # writes them, the goals the WTW app solves with; the sparse goals equal
  # them for goals from 1e-4 to 1 that are not halfway at the 8th decimal
  # place (ADR 0034).
  skip_if_not_installed("yaml")
  set.seed(171)
  goals <- c(
    stats::runif(500, 1e-4, 1),
    10^stats::runif(500, -4, 0),
    0.0617862704675645, 0.588198337575679, 1e-4, 1 / 3, 2 / 3, 0.2,
    0.99999996, 1
  )
  scaled <- goals * 1e7
  tie <- abs(scaled - floor(scaled) - 0.5) < 1e-6
  goals <- goals[!tie & goals >= 1e-4 & goals <= 1]
  from_yaml <- vapply(
    goals, function(x) yaml::yaml.load(yaml::as.yaml(x)), numeric(1)
  )
  expect_identical(round(goals, 7), from_yaml)
})

test_that("goal_decimals is checked", {
  skip_if_not_installed("prioritizr")
  project <- sparse_rij_dir()
  run <- function(x) {
    write_wtw_sparse_project(project, sparse_metadata(), goal_decimals = x)
  }
  expect_snapshot(error = TRUE, {
    run(-1)
    run(2.5)
    run(NA)
    run(c(3, 7))
    run("7")
  })
  expect_false(dir.exists(file.path(project, "wtw")))
})

test_that("metadata is read from a file, as step 05 reads it", {
  skip_if_not_installed("prioritizr")
  metadata <- sparse_metadata()
  metadata$Theme[1] <- "Café sedges"
  metadata$Goal[2] <- NA
  dir <- tempfile("meta")
  dir.create(dir)

  # UTF-8, as write.csv() writes it, NA written as NA
  path <- file.path(dir, "utf8.csv")
  utils::write.csv(metadata, path, row.names = FALSE, fileEncoding = "UTF-8")
  project <- run_sparse_project(metadata = path)
  layers <- utils::read.csv(
    file.path(project, "wtw", "layers.csv"),
    encoding = "UTF-8"
  )
  expect_identical(layers$theme[1], "Café sedges")
  expect_identical(layers$goal[1:2], c(0.5, NA))

  # Windows-1252 and UTF-8 with a byte order mark give the same table
  path_1252 <- file.path(dir, "cp1252.csv")
  utils::write.csv(
    metadata, path_1252,
    row.names = FALSE, fileEncoding = "CP1252"
  )
  path_bom <- file.path(dir, "bom.csv")
  writeBin(
    c(as.raw(c(0xef, 0xbb, 0xbf)), readBin(path, "raw", file.size(path))),
    path_bom
  )
  for (p in c(path_1252, path_bom)) {
    project_p <- run_sparse_project(metadata = p)
    expect_identical(
      readLines(file.path(project_p, "wtw", "layers.csv")),
      readLines(file.path(project, "wtw", "layers.csv"))
    )
  }

  # A data frame gives the same files as its CSV
  project_df <- run_sparse_project(metadata = metadata)
  expect_identical(
    readLines(file.path(project_df, "wtw", "layers.csv")),
    readLines(file.path(project, "wtw", "layers.csv"))
  )
})

test_that("checks 1 to 3 and the other metadata checks stop", {
  skip_if_not_installed("prioritizr")
  project <- sparse_rij_dir()
  run <- function(metadata) write_wtw_sparse_project(project, metadata)

  # Check 1: a metadata row with no layer
  extra <- sparse_metadata()[c(1:8, 1), ]
  extra$File[9] <- "missing.tif"
  expect_snapshot(run(extra), error = TRUE)
  # Check 2: a layer with no metadata row
  expect_snapshot(run(sparse_metadata()[-4, ]), error = TRUE)
  # Check 3: an invalid Type
  bad_type <- sparse_metadata()
  bad_type$Type[4:5] <- c("feature", NA)
  expect_snapshot(run(bad_type), error = TRUE)
  # A File repeated, a Goal that is not a number
  expect_snapshot(run(sparse_metadata()[c(1:8, 8), ]), error = TRUE)
  bad_goal <- sparse_metadata()
  bad_goal$Goal[1] <- "high"
  expect_snapshot(run(bad_goal), error = TRUE)
  # A missing column
  expect_snapshot(run(sparse_metadata()[-14]), error = TRUE)
  expect_false(dir.exists(file.path(project, "wtw")))
})

test_that("names repeated by the theme rename stop", {
  skip_if_not_installed("prioritizr")
  groups <- sparse_groups()
  rownames(groups$features$rij)[2] <- "T_sp_a"
  project <- sparse_rij_dir(groups = groups)
  metadata <- sparse_metadata()
  metadata$File[3] <- "T_sp_a.tif"
  expect_snapshot(
    write_wtw_sparse_project(project, metadata),
    error = TRUE
  )
})

test_that("arguments and inputs are checked", {
  skip_if_not_installed("prioritizr")
  project <- sparse_rij_dir()
  run <- function(...) {
    args <- list(...)
    defaults <- list(project_dir = project, metadata = sparse_metadata())
    defaults[names(args)] <- args
    do.call(write_wtw_sparse_project, defaults)
  }
  expect_snapshot(error = TRUE, {
    run(project_dir = 1)
    run(metadata = 1)
    run(rij_dir = "/abs/rij")
    run(output_dir = NA)
    run(output_dir = "RIJ")
    run(overwrite = "yes")
  })
  expect_error(run(metadata = "no_such.csv"), "must be an existing file")
  expect_error(run(rij_dir = "none"), "Run `extract_wtw_natdata_sparse\\(\\)`")
  expect_error(
    write_wtw_sparse_project(project),
    "wtw-metadata.csv"
  )

  # A group matrix that doesn't match layers.csv
  saveRDS(
    sparse_groups()$include_pa$rij[, 1:4, drop = FALSE],
    file.path(project, "rij", "include_pa.rds")
  )
  expect_error(run(), "does not match")
})

test_that("overwrite = FALSE stops before writing; other files are kept", {
  skip_if_not_installed("prioritizr")
  project <- sparse_rij_dir()
  wtw_dir <- file.path(project, "wtw")
  dir.create(wtw_dir)
  # The standard format's files in the same folder are not touched
  writeLines("standard", file.path(wtw_dir, "x-configs.yaml"))
  suppressWarnings(write_wtw_sparse_project(project, sparse_metadata()))
  expect_identical(readLines(file.path(wtw_dir, "x-configs.yaml")), "standard")

  before <- file.info(file.path(wtw_dir, "layers.csv"))$mtime
  error <- expect_error(
    write_wtw_sparse_project(project, sparse_metadata(), overwrite = FALSE),
    "already exist"
  )
  expect_identical(file.info(file.path(wtw_dir, "layers.csv"))$mtime, before)

  # Another output_dir
  suppressWarnings(write_wtw_sparse_project(
    project, sparse_metadata(),
    output_dir = "sparse/out", overwrite = FALSE
  ))
  expect_true(file.exists(file.path(project, "sparse", "out", "layers.csv")))
})

test_that("no layer left writes empty tables", {
  skip_if_not_installed("prioritizr")
  groups <- sparse_groups()["weight_carbon"]
  groups$weight_carbon$rij <- groups$weight_carbon$rij["W_sum0", ,
    drop = FALSE
  ]
  project <- sparse_rij_dir(groups = groups)
  metadata <- sparse_metadata()[6, ]
  expect_warning(
    table <- write_wtw_sparse_project(project, metadata),
    "W_sum0.tif"
  )
  expect_identical(nrow(table), 0L)
  layers_csv <- utils::read.csv(file.path(project, "wtw", "layers.csv"))
  expect_identical(nrow(layers_csv), 0L)
  expect_identical(
    readRDS(file.path(project, "wtw", "boundary.rds"))[1, 1], 4000
  )
})

test_that("the sparse project equals step 05 on the standard format (parity)", {
  skip_if_not_installed("sf")
  skip_if_not_installed("prioritizr")
  # The cover layer also as an include and an exclude, FLT4S, so its values
  # 0.4, 1.6, 2.2 and 7.25 are classified at 0.5
  catalogue <- sparse_catalogue()
  extra <- catalogue[c(3, 3), ]
  extra$product_id <- 5:6
  extra$type <- c("include", "exclude")
  extra$category <- c("protected", "urban")
  extra$short_name <- c("FIX_I", "FIX_E")
  extra$prefix <- c("I_", "E_")
  extra$wtw_file_name <- c("I_cover.tif", "E_cover.tif")
  catalogue <- rbind(catalogue, extra)
  natdata <- fixture_natdata_dir(catalogue)
  template <- fixture_template()
  cat_all <- read_natdata_metadata(natdata, active_only = FALSE)

  for (aoi in c("inside", "edge", "straddle")) {
    project <- fixture_project(aoi)
    suppressMessages(extract_wtw_natdata(natdata, project, progress = NULL))
    rij <- suppressMessages(
      extract_wtw_natdata_sparse(natdata, project, progress = NULL)
    )
    metadata <- wtw_layer_metadata(
      data.frame(
        file = rij$metadata_file, subdir = rij$subdir,
        n_values = rij$n_values, max = rij$max, product_id = rij$product_id
      ),
      cat_all, fixture_species()
    )
    table <- suppressWarnings(write_wtw_sparse_project(project, metadata))
    x <- read_sparse_project(file.path(project, "wtw"))

    # Step 05 on the standard format's GeoTIFFs: drop layers summing to 0,
    # rename themes, clamp weights, classify includes and excludes; the
    # attribute values are those of the planning units
    cells <- readRDS(file.path(project, "wtw", "pu_cells.rds"))
    xy <- terra::xyFromCell(template, cells)
    tifs <- file.path(
      project, "tifs", rij$subdir[match(metadata$File, rij$metadata_file)],
      metadata$File
    )
    r <- terra::rast(tifs)
    names(r) <- sub("\\.tif$", "", metadata$File)
    keep <- which(terra::global(r, "sum", na.rm = TRUE)$sum != 0)
    r <- r[[keep]]
    type <- metadata$Type[keep]
    out <- list()
    for (k in seq_along(type)) {
      layer <- r[[k]]
      if (type[k] == "theme") {
        names(layer) <- gsub(".", "_", names(layer), fixed = TRUE)
      } else if (type[k] == "weight") {
        layer <- terra::clamp(layer, lower = 0)
      } else {
        layer <- terra::classify(
          layer,
          matrix(c(-Inf, 0.5, 0, 0.5, Inf, 1), ncol = 3, byrow = TRUE)
        )
      }
      out[[names(layer)]] <- as.numeric(terra::extract(layer, xy)[[1]])
    }
    expect_setequal(rownames(x), names(out))
    for (name in names(out)) {
      expect_identical(as.numeric(x[name, ]), out[[name]], label = name)
    }
    # Types and goals from the metadata, by layer
    k <- match(table$metadata_file, metadata$File)
    expect_identical(table$type, metadata$Type[k])
    expect_identical(
      table$goal, round(suppressWarnings(as.numeric(metadata$Goal[k])), 7)
    )
  }
})

# read_wtw_sparse_project() and load_wtw_sparse_matrices(), the readers of
# the sparse project, on the hand-built project above.
#
# wtw-solve reads a sparse project with them, and relies on (ADR 0029):
# read_wtw_sparse_project() returning layers.csv typed as
# write_wtw_sparse_project() returns it (`goal` a number, `NA` where
# missing; `theme` text); load_wtw_sparse_matrices() returning
# list(theme, weight, include, exclude, boundary, pu_cells), each type a
# dgCMatrix with the layers' names as row names and one column per
# planning unit, 0-row for a type with no layer; `names` keeping only
# those layers; and both stopping on a project that does not match its
# layers.csv. Goal ranges and planning-unit area are wtw-solve's own.

test_that("read_wtw_sparse_project() returns layers.csv typed (wtw-solve)", {
  skip_if_not_installed("prioritizr")
  project <- sparse_rij_dir()
  table <- suppressWarnings(
    write_wtw_sparse_project(project, sparse_metadata())
  )
  x <- read_wtw_sparse_project(file.path(project, "wtw"))
  expect_identical(x, table)
  expect_type(x$goal, "double")
  expect_identical(x$goal, c(0.5, 0.25, NA, NA, NA, NA))
  expect_identical(x$theme, c("Species", "Species", NA, NA, NA, NA))
  expect_type(x$row, "integer")

  # No layer left: an empty table, typed
  groups <- sparse_groups()["weight_carbon"]
  groups$weight_carbon$rij <- groups$weight_carbon$rij["W_sum0", ,
    drop = FALSE
  ]
  project <- sparse_rij_dir(groups = groups)
  table <- suppressWarnings(
    write_wtw_sparse_project(project, sparse_metadata()[6, ])
  )
  expect_identical(read_wtw_sparse_project(file.path(project, "wtw")), table)
})

test_that("load_wtw_sparse_matrices() gives the matrices by type (wtw-solve)", {
  skip_if_not_installed("prioritizr")
  wtw_dir <- file.path(run_sparse_project(), "wtw")
  x <- load_wtw_sparse_matrices(wtw_dir)
  expect_named(
    x, c("theme", "weight", "include", "exclude", "boundary", "pu_cells")
  )
  for (type in c("theme", "weight", "include", "exclude")) {
    expect_s4_class(x[[type]], "dgCMatrix")
    expect_identical(ncol(x[[type]]), 5L)
    expect_null(colnames(x[[type]]))
  }
  # Known answer: the final values of each type's layers
  as_values <- function(m) {
    out <- as.matrix(m)
    dimnames(out) <- list(rownames(m), NULL)
    out
  }
  expect_identical(
    as_values(x$theme),
    rbind(T_sp_c = c(2, 1, 0, 0, 0), T_sp_a = c(1, 0, 0, 1, 1))
  )
  expect_identical(
    as_values(x$weight),
    rbind(W_carbon = c(0, 0, 2.5, 4, 0), W_neg = c(0, 0, 0, 0, 0))
  )
  expect_identical(as_values(x$include), rbind(I_pa = c(0, 0, 1, 1, 1)))
  expect_identical(as_values(x$exclude), rbind(E_low = c(0, 0, 0, 0, 0)))
  expect_identical(x$boundary, readRDS(file.path(wtw_dir, "boundary.rds")))
  expect_identical(dim(x$boundary), c(5L, 5L))
  expect_identical(x$boundary[1, 1], 4000)
  expect_identical(x$pu_cells, c(1L, 2L, 4L, 5L, 6L))
})

test_that("load_wtw_sparse_matrices() keeps the named layers (wtw-solve)", {
  skip_if_not_installed("prioritizr")
  wtw_dir <- file.path(run_sparse_project(), "wtw")
  layers <- read_wtw_sparse_project(wtw_dir)
  x <- load_wtw_sparse_matrices(wtw_dir, layers, names = c("I_pa", "T_sp_a"))
  expect_identical(rownames(x$theme), "T_sp_a")
  expect_identical(as.numeric(x$theme), c(1, 0, 0, 1, 1))
  expect_identical(rownames(x$include), "I_pa")
  # Types with none are 0-row dgCMatrix with one column per planning unit
  for (type in c("weight", "exclude")) {
    expect_s4_class(x[[type]], "dgCMatrix")
    expect_identical(dim(x[[type]]), c(0L, 5L))
    expect_null(rownames(x[[type]]))
  }

  # A file with no named layer is not read
  saveRDS("not a matrix", file.path(wtw_dir, "weight_carbon.rds"))
  expect_no_error(load_wtw_sparse_matrices(wtw_dir, layers, names = "I_pa"))
  expect_error(
    load_wtw_sparse_matrices(wtw_dir, layers, names = "W_neg"),
    "does not match"
  )
  expect_error(
    load_wtw_sparse_matrices(wtw_dir, layers, names = c("I_pa", "nope")),
    "Unknown"
  )
  expect_error(
    load_wtw_sparse_matrices(wtw_dir, layers, names = 1),
    "must be `NULL` or a character vector"
  )
})

test_that("read_wtw_sparse_project() checks the project", {
  skip_if_not_installed("prioritizr")
  wtw_dir <- file.path(run_sparse_project(), "wtw")
  path <- file.path(wtw_dir, "layers.csv")
  good <- utils::read.csv(path, colClasses = "character", na.strings = "")
  rewrite <- function(x) {
    utils::write.csv(x, path, row.names = FALSE, na = "")
  }
  expect_error(read_wtw_sparse_project(1), "single folder path")
  expect_error(read_wtw_sparse_project(tempfile()), "existing folder")

  x <- good
  x$goal <- NULL
  rewrite(x)
  expect_error(read_wtw_sparse_project(wtw_dir), "Missing column: goal")
  x <- good
  x$goal[1] <- "half"
  rewrite(x)
  expect_error(read_wtw_sparse_project(wtw_dir), "numbers in goal")
  x <- good
  x$row[2] <- "1.5"
  rewrite(x)
  expect_error(read_wtw_sparse_project(wtw_dir), "numbers in row")
  x <- good
  x$row[2] <- "3"
  rewrite(x)
  expect_error(read_wtw_sparse_project(wtw_dir), "rows 1 to n")
  x <- good
  x$name[2] <- "T_sp_c"
  rewrite(x)
  expect_error(read_wtw_sparse_project(wtw_dir), "Repeated")
  x <- good
  x$type[3] <- "cost"
  rewrite(x)
  expect_error(read_wtw_sparse_project(wtw_dir), "W_carbon")
  x <- good
  x$file[6] <- "exclude_other.rds"
  rewrite(x)
  expect_error(read_wtw_sparse_project(wtw_dir), "exclude_other.rds")

  rewrite(good)
  expect_no_error(read_wtw_sparse_project(wtw_dir))
  file.remove(file.path(wtw_dir, "boundary.rds"))
  expect_error(read_wtw_sparse_project(wtw_dir), "boundary.rds")
})

test_that("load_wtw_sparse_matrices() checks the matrices as it reads", {
  skip_if_not_installed("prioritizr")
  wtw_dir <- file.path(run_sparse_project(), "wtw")
  layers <- read_wtw_sparse_project(wtw_dir)
  load <- function(...) load_wtw_sparse_matrices(wtw_dir, layers, ...)
  expect_error(
    load_wtw_sparse_matrices(wtw_dir, layers = 1),
    "must be a data frame"
  )
  expect_error(
    load_wtw_sparse_matrices(wtw_dir, layers[c("file", "row", "name")]),
    "Missing column: type"
  )
  # The checks of read_wtw_sparse_project() apply to a table given
  x <- layers
  x$type[1] <- "cost"
  expect_error(load_wtw_sparse_matrices(wtw_dir, x), "T_sp_c")

  path <- file.path(wtw_dir, "include_pa.rds")
  rij <- readRDS(path)
  saveRDS(rij[, 1:4, drop = FALSE], path)
  expect_error(load(), "include_pa.rds.*does not match")
  saveRDS(as.matrix(rij), path)
  expect_error(load(), "does not match")
  renamed <- rij
  rownames(renamed) <- "I_other"
  saveRDS(renamed, path)
  expect_error(load(), "does not match")
  saveRDS(rij, path)
  expect_no_error(load())

  # Rows out of order in layers.csv are a mismatch with the row names
  x <- layers
  x$row[1:2] <- 2:1
  expect_error(load_wtw_sparse_matrices(wtw_dir, x), "does not match")

  bm_path <- file.path(wtw_dir, "boundary.rds")
  bm <- readRDS(bm_path)
  saveRDS(bm[1:4, 1:4], bm_path)
  expect_error(load(), "must be 5 by 5")
  saveRDS(bm, bm_path)
  saveRDS(c(1, NA, 4, 5, 6), file.path(wtw_dir, "pu_cells.rds"))
  expect_error(load(), "no missing value")
})
