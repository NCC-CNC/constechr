# Tests for write_rasters(). Expected values are worked out by hand from the
# fixtures in helper-fixtures.R: fixture_features() holds sp_a (1 in cells 34
# 35 45 46 56), sp_b (1 in 91 92 93) and cover (0.4 in cell 3, 1.6 in 45, 2.2
# in 89, 7.25 in 100), 0 in other cells with template data and NA in cells 1
# 2 11 12. As integers, cover rounds to 0, 2, 2 and 7, and truncates to 0, 1,
# 2 and 7.

skip_if_not_installed("terra")
skip_if_not_installed("sf")

test_that("one file per layer is written as <prefix><layer name>.tif", {
  folder <- tempfile("write")
  x <- fixture_features()
  paths <- write_rasters(x, folder, prefix = "T_", datatype = "FLT4S")

  expect_true(dir.exists(folder))
  expect_identical(names(paths), c("sp_a", "sp_b", "cover"))
  expect_identical(
    unname(paths),
    file.path(folder, c("T_sp_a.tif", "T_sp_b.tif", "T_cover.tif"))
  )
  expect_true(all(file.exists(paths)))
  for (layer in names(x)) {
    r <- terra::rast(paths[[layer]])
    expect_identical(names(r), layer)
    expect_identical(terra::datatype(r), "FLT4S")
    expect_true(on_template_grid(r))
    expect_equal(
      terra::values(r, mat = FALSE), terra::values(x[[layer]], mat = FALSE),
      tolerance = 1e-7
    )
  }
  # Returned invisibly
  expect_invisible(write_rasters(x, folder, datatype = "FLT4S"))
})

test_that("integer types are rounded halves away from zero, or truncated", {
  folder <- tempfile("write")
  cover <- fixture_features()[["cover"]]

  paths <- write_rasters(cover, folder, datatype = "INT1U")
  expect_identical(terra::datatype(terra::rast(paths)), "INT1U")
  expect_equal(file_values(paths), cover_values(c(0, 2, 2, 7)))

  paths <- write_rasters(cover, folder, datatype = "INT1U", round_int = FALSE)
  expect_equal(file_values(paths), cover_values(c(0, 1, 2, 7)))

  # Halves and negative values: 0.5 to 1, -0.5 to -1, 2.5 to 3, -1.5 to -2
  # when rounded; 0, 0, 2 and -1 when truncated.
  halves <- terra::rast(nrows = 1, ncols = 4, vals = c(0.5, -0.5, 2.5, -1.5))
  names(halves) <- "halves"
  paths <- write_rasters(halves, folder, datatype = "INT2S")
  expect_equal(file_values(paths), c(1, -1, 3, -2))
  paths <- write_rasters(halves, folder, datatype = "INT2S", round_int = FALSE)
  expect_equal(file_values(paths), c(0, 0, 2, -1))
})

test_that("float types are never rounded", {
  folder <- tempfile("write")
  cover <- fixture_features()[["cover"]]
  for (round_int in c(TRUE, FALSE)) {
    paths <- write_rasters(
      cover, folder,
      datatype = "FLT8S", round_int = round_int
    )
    expect_identical(file_values(paths), cover_values(c(0.4, 1.6, 2.2, 7.25)))
  }
})

test_that("datatype = NULL uses each layer's stored data type", {
  folder <- tempfile("write")
  x <- fixture_features()
  sp_a <- terra::rast(fixture_file(x[["sp_a"]], "sp_a", "INT1U"))
  cover <- terra::rast(fixture_file(x[["cover"]], "cover", "FLT4S"))

  paths <- write_rasters(c(sp_a, cover), folder)
  expect_identical(terra::datatype(terra::rast(paths[["sp_a"]])), "INT1U")
  expect_identical(terra::datatype(terra::rast(paths[["cover"]])), "FLT4S")
  expect_equal(
    file_values(paths[["cover"]]), cover_values(c(0.4, 1.6, 2.2, 7.25)),
    tolerance = 1e-7
  )

  # A path works the same as the raster read from it
  paths <- write_rasters(terra::sources(cover), folder, prefix = "p_")
  expect_identical(basename(paths), "p_cover.tif")
  expect_identical(terra::datatype(terra::rast(paths)), "FLT4S")

  # datatype overrides the stored type
  paths <- write_rasters(c(sp_a, cover), folder, datatype = "INT2U")
  expect_identical(
    unname(terra::datatype(terra::rast(unname(paths)))), c("INT2U", "INT2U")
  )
  expect_equal(file_values(paths[["cover"]]), cover_values(c(0, 2, 2, 7)))

  # An in-memory layer has no stored type, so each file's type is inferred
  # from its values: sp_a and sp_b are 0 and 1 (INT1U), cover has decimals
  # (FLT4S). A file-backed layer beside them keeps its stored type.
  expect_message(
    paths <- write_rasters(x, folder, prefix = "m_"),
    "inferred from its values"
  )
  types <- vapply(
    paths, function(p) terra::datatype(terra::rast(p)), character(1)
  )
  expect_identical(types, c(sp_a = "INT1U", sp_b = "INT1U", cover = "FLT4S"))
  expect_equal(
    file_values(paths[["cover"]]), cover_values(c(0.4, 1.6, 2.2, 7.25)),
    tolerance = 1e-7
  )
  paths <- suppressMessages(
    write_rasters(c(sp_a, x[["sp_b"]]), folder, prefix = "n_")
  )
  types <- vapply(
    paths, function(p) terra::datatype(terra::rast(p)), character(1)
  )
  expect_identical(types, c(sp_a = "INT1U", sp_b = "INT1U"))
})

test_that("multiband = TRUE writes all layers to filename", {
  folder <- tempfile("write")
  x <- fixture_features()
  out <- file.path(folder, "sub", "features.tif")
  path <- write_rasters(x, datatype = "INT1U", multiband = TRUE, filename = out)

  expect_identical(path, out)
  r <- terra::rast(out)
  expect_identical(names(r), c("sp_a", "sp_b", "cover"))
  expect_identical(unname(terra::datatype(r)), rep("INT1U", 3))
  expect_equal(dim(r), c(10, 10, 3))
  expect_equal(layer_values(r)$cover, cover_values(c(0, 2, 2, 7)))
  expect_equal(layer_values(r)$sp_a, layer_values(x)$sp_a)

  # output_dir and prefix are not used with filename
  path <- write_rasters(
    x, "ignored",
    prefix = "ignored_",
    datatype = "INT1U", multiband = TRUE, filename = out
  )
  expect_identical(path, out)
  expect_false(dir.exists("ignored"))

  # Repeated layer names are fine in one file
  names(x) <- c("a", "a", "b")
  write_rasters(x, datatype = "FLT4S", multiband = TRUE, filename = out)
  expect_identical(names(terra::rast(out)), c("a", "a", "b"))
})

test_that("multiband = TRUE without filename uses the source file's name", {
  folder <- tempfile("write")
  x <- fixture_features()
  src <- fixture_file(x, "features", "FLT4S")

  path <- write_rasters(src, folder, prefix = "T_", multiband = TRUE)
  expect_identical(path, file.path(folder, "T_features.tif"))
  r <- terra::rast(path)
  expect_identical(names(r), c("sp_a", "sp_b", "cover"))
  expect_identical(unname(terra::datatype(r)), rep("FLT4S", 3))

  # A subset of the file's layers is still read from that one file
  path <- write_rasters(
    terra::rast(src)[[c("sp_a", "cover")]], folder,
    datatype = "INT1U", multiband = TRUE
  )
  expect_identical(path, file.path(folder, "features.tif"))
  expect_equal(
    layer_values(terra::rast(path))$cover, cover_values(c(0, 2, 2, 7))
  )

  # No name can be worked out for an in-memory raster
  expect_error(
    write_rasters(x, folder, datatype = "INT1U", multiband = TRUE),
    "not read from one file"
  )
  # nor one read from several files
  a <- terra::rast(fixture_file(x[["sp_a"]], "sp_a", "INT1U"))
  b <- terra::rast(fixture_file(x[["sp_b"]], "sp_b", "INT1U"))
  expect_error(
    write_rasters(c(a, b), folder, multiband = TRUE),
    "not read from one file"
  )
  # Mixed stored types in one file: the type is inferred from all values
  # (cover's decimals make it FLT4S)
  cover <- terra::rast(fixture_file(x[["cover"]], "cover", "FLT4S"))
  out <- tempfile(fileext = ".tif")
  expect_message(
    write_rasters(c(a, cover), multiband = TRUE, filename = out),
    "different stored data types"
  )
  expect_identical(unname(terra::datatype(terra::rast(out))), rep("FLT4S", 2))
})

test_that("filename takes a one-layer raster whatever multiband is", {
  folder <- tempfile("write")
  cover <- fixture_features()[["cover"]]
  out <- file.path(folder, "my cover.tif")

  path <- write_rasters(cover, datatype = "INT1U", filename = out)
  expect_identical(path, out)
  expect_identical(names(terra::rast(out)), "cover")
  expect_equal(file_values(out), cover_values(c(0, 2, 2, 7)))

  path <- write_rasters(
    cover,
    datatype = "INT1U", multiband = TRUE, filename = out
  )
  expect_identical(path, out)

  # Several layers to one filename need multiband = TRUE
  expect_error(
    write_rasters(fixture_features(), datatype = "INT1U", filename = out),
    "names one file"
  )
})

test_that("write_rasters() matches wtw-data-prep2's rij_to_raster()", {
  # wtw-data-prep2's rij_to_raster() (at 4e8333a) filled the national
  # template with each clipped rij row, rounded unless the data type was a
  # float, cropped to the AOI raster's extent and wrote
  # <output_folder>/<prefix><name>.tif in datatype. Its output on the inside
  # AOI ("touches"), captured once with terra 1.9.34, is a 3 x 3 grid (cells
  # 34 to 56 of the template) per kept row:
  #   T_sp_a.tif  INT1U  1 1 0 0 1 1 0 0 1
  #   T_cover.tif INT1U  0 0 0 0 2 0 0 0 0
  # and the same values as doubles for FLT4S (cover 1.6 in the middle cell).
  skip_if_not_installed("Matrix")
  template <- fixture_template()
  pu <- fixture_pu("inside")
  rij <- suppressMessages(clip_rij_matrix(fixture_rij(), pu, template))
  r <- rij_matrix_to_raster(rij, template, pu)
  folder <- tempfile("write")

  paths <- write_rasters(r, folder, prefix = "T_", datatype = "INT1U")
  expect_identical(basename(paths), c("T_sp_a.tif", "T_cover.tif"))
  expect_equal(file_values(paths[["sp_a"]]), c(1, 1, 0, 0, 1, 1, 0, 0, 1))
  expect_equal(file_values(paths[["cover"]]), c(0, 0, 0, 0, 2, 0, 0, 0, 0))
  expect_identical(terra::datatype(terra::rast(paths[["cover"]])), "INT1U")

  paths <- write_rasters(r, folder, prefix = "T_", datatype = "FLT4S")
  expect_equal(
    file_values(paths[["cover"]]), c(0, 0, 0, 0, 1.6, 0, 0, 0, 0),
    tolerance = 1e-7
  )
})

test_that("NA cells are written as the data type's NoData value", {
  folder <- tempfile("write")
  path <- write_rasters(fixture_template(), folder, datatype = "INT1U")
  v <- file_values(path)
  expect_equal(which(is.na(v)), fixture_na_cells())
  expect_equal(v[-fixture_na_cells()], setdiff(1:100, fixture_na_cells()))
})

test_that("overwrite and the input's own files are checked first", {
  folder <- tempfile("write")
  x <- fixture_features()
  paths <- write_rasters(x, folder, datatype = "INT1U")

  # overwrite = TRUE (the default) replaces the files
  paths <- write_rasters(x, folder, datatype = "INT2S")
  expect_identical(terra::datatype(terra::rast(paths[["cover"]])), "INT2S")

  # overwrite = FALSE writes nothing if any file exists
  unlink(paths[["sp_a"]])
  expect_error(
    write_rasters(x, folder, datatype = "INT1U", overwrite = FALSE),
    "already exist"
  )
  expect_false(file.exists(paths[["sp_a"]]))
  expect_error(
    write_rasters(
      x,
      datatype = "INT1U", multiband = TRUE, filename = paths[["cover"]],
      overwrite = FALSE
    ),
    "already exists"
  )

  # The input's own file is never an output, even with overwrite = TRUE
  src <- fixture_file(x[["cover"]], "cover", "FLT4S")
  expect_error(write_rasters(src, dirname(src)), "read from")
  expect_error(write_rasters(src, filename = src), "read from")
  multi <- fixture_file(x, "features", "FLT4S")
  expect_error(
    write_rasters(multi, dirname(multi), multiband = TRUE),
    "read from"
  )
})

test_that("files a failed call created are removed", {
  folder <- tempfile("write")
  dir.create(folder)
  x <- fixture_features()
  kept <- file.path(folder, "sp_b.tif")
  writeLines("not a raster", kept)
  local_mocked_bindings(
    write_raster = function(x, filename, ...) {
      if (basename(filename) == "cover.tif") stop("disk full")
      writeLines("written", filename)
    }
  )
  expect_error(
    write_rasters(x, folder, datatype = "INT1U"),
    "files this call created were removed"
  )
  # sp_a.tif was created, so removed; sp_b.tif existed, so kept
  expect_false(file.exists(file.path(folder, "sp_a.tif")))
  expect_true(file.exists(kept))
  expect_false(file.exists(file.path(folder, "cover.tif")))
})

test_that("output_dir and prefix make folders, including subfolders", {
  folder <- file.path(tempfile("write"), "a", "b")
  cover <- fixture_features()[["cover"]]
  path <- write_rasters(cover, paste0(folder, "/"),
    prefix = "sub/T_",
    datatype = "INT1U"
  )
  expect_identical(unname(path), file.path(folder, "sub/T_cover.tif"))
  expect_true(file.exists(path))
})

test_that("the removed dir argument is an error (#109)", {
  folder <- tempfile("write")
  cover <- fixture_features()[["cover"]]
  expect_error(
    write_rasters(cover, dir = folder, datatype = "INT1U"),
    "unused argument"
  )
  expect_false(dir.exists(folder))
})

test_that("layer names must be usable file names with one file per layer", {
  folder <- tempfile("write")
  x <- fixture_features()
  names(x) <- c("a", "A", "b")
  expect_error(write_rasters(x, folder, datatype = "INT1U"), "ignoring case")
  names(x) <- c("a", "b/c", "d")
  expect_error(write_rasters(x, folder, datatype = "INT1U"), "path separators")
  names(x) <- c("a", "b:c", "d")
  expect_error(write_rasters(x, folder, datatype = "INT1U"), "path separators")
  names(x) <- c("a", "", "d")
  expect_error(
    write_rasters(x, folder, datatype = "INT1U"), "must not be empty"
  )
  expect_false(dir.exists(folder))
})

test_that("invalid arguments give clear errors", {
  x <- fixture_features()
  folder <- tempfile("write")
  expect_snapshot(error = TRUE, {
    write_rasters(1, folder)
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, datatype = "INT1U")
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, c("a", "b"), datatype = "INT1U")
  })
  file <- tempfile()
  writeLines("a file", file)
  expect_snapshot(
    error = TRUE,
    {
      write_rasters(x, file, datatype = "INT1U")
    },
    transform = function(x) sub(file, "<file>", x, fixed = TRUE)
  )
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, prefix = NA, datatype = "INT1U")
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, prefix = "a?", datatype = "INT1U")
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, datatype = "INT1")
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, datatype = "INT1U", round_int = NA)
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, datatype = "INT1U", multiband = "yes")
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, datatype = "INT1U", overwrite = NULL)
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, datatype = "INT1U", multiband = TRUE, filename = 1)
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, datatype = "INT1U", filename = "x.tif")
  })
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, datatype = "INT1U", multiband = TRUE)
  })
  names(x) <- c("a", "A", "b/c")
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, datatype = "INT1U")
  })
  names(x) <- c("a", "A", "b")
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, datatype = "INT1U")
  })
  names(x) <- c("a", "", "")
  expect_snapshot(error = TRUE, {
    write_rasters(x, folder, datatype = "INT1U")
  })
})

test_that("check_value_fits_datatype() matches what terra writes", {
  call <- environment()
  fits <- function(x, datatype) {
    tryCatch(
      {
        check_value_fits_datatype(x, datatype, "x", "datatype", call)
        TRUE
      },
      error = function(e) FALSE
    )
  }
  # The values just inside and just outside each type's stored range
  limits <- list(
    INT1U = c(0, 254), INT2U = c(0, 65534), INT2S = c(-32767, 32767),
    INT4U = c(0, 4294967294), INT4S = c(-2147483647, 2147483647)
  )
  r <- terra::rast(nrows = 1, ncols = 4)
  for (datatype in names(limits)) {
    inside <- limits[[datatype]]
    outside <- inside + c(-1, 1)
    expect_true(all(vapply(inside, fits, logical(1), datatype)))
    expect_false(any(vapply(outside, fits, logical(1), datatype)))
    # terra writes the values inside and turns those outside into NoData
    terra::values(r) <- c(inside, outside)
    path <- tempfile(fileext = ".tif")
    suppressWarnings(terra::writeRaster(r, path, datatype = datatype))
    expect_equal(file_values(path), c(inside, NA, NA), label = datatype)
  }
  # Integer types are checked after rounding halves away from zero
  expect_true(fits(254.4, "INT1U"))
  expect_false(fits(254.5, "INT1U"))
  expect_true(fits(-0.4, "INT1U"))
  expect_false(fits(-0.5, "INT1U"))
  # Float types take any finite value in their range
  expect_true(fits(-1e38, "FLT4S"))
  expect_false(fits(1e39, "FLT4S"))
  expect_true(fits(1e300, "FLT8S"))
  expect_true(fits(-1, "INT8S"))
  expect_false(fits(-1, "INT8U"))
})

# write_raster_file() ----------------------------------------------------

# A one-row in-memory raster holding `v`.
row_raster <- function(v) {
  r <- terra::rast(nrows = 1, ncols = length(v), vals = v)
  names(r) <- "v"
  r
}

test_that("write_raster_file() infers an in-memory raster's data type", {
  folder <- tempfile("write")
  out <- file.path(folder, "v.tif")
  cases <- list(
    list(v = c(0, 100, 254, NA), type = "INT1U"),
    list(v = c(0, 255), type = "INT2U"),
    list(v = c(0, 65535), type = "INT4U"),
    list(v = c(-1, 0, 100), type = "INT2S"),
    list(v = c(-32768, 0), type = "INT4S"),
    list(v = c(0.5, 2, NA), type = "FLT4S"),
    list(v = c(0, 2^32), type = "FLT4S"),
    list(v = c(-1, 1e39), type = "FLT8S"),
    list(v = c(NA, NA), type = "INT1U")
  )
  for (case in cases) {
    expect_message(
      write_raster_file(row_raster(case$v), out),
      case$type,
      fixed = TRUE
    )
    expect_identical(terra::datatype(terra::rast(out)), case$type)
    expect_equal(
      file_values(out), as.numeric(case$v),
      tolerance = 1e-7, label = paste(case$v, collapse = " ")
    )
  }
})

test_that("write_raster_file() names the inferred type and why", {
  # A relative path, so the messages are the same on every system
  folder <- tempfile("write")
  dir.create(folder)
  old <- setwd(folder)
  on.exit(setwd(old), add = TRUE)
  out <- "v.tif"
  expect_snapshot(write_raster_file(row_raster(c(0, 254)), out))
  x <- c(row_raster(c(-1, 2)), row_raster(c(0.5, NA)))
  expect_snapshot(write_raster_file(x, out))
  a <- terra::rast(fixture_file(row_raster(c(0, 1)), "a", "INT1U"))
  b <- terra::rast(fixture_file(row_raster(c(0, 300)), "b", "INT2U"))
  expect_snapshot(write_raster_file(c(a, b), out))
  # Different stored types: inferred from all values, 0 to 300
  expect_identical(
    unname(terra::datatype(terra::rast(out))), c("INT2U", "INT2U")
  )
})

test_that("write_raster_file() keeps a stored type and takes a given one", {
  folder <- tempfile("write")
  cover <- fixture_features()[["cover"]]
  src <- fixture_file(cover, "cover", "INT2S")

  # A file-backed raster keeps its stored type, with no message, as does a
  # path to it
  out <- file.path(folder, "a.tif")
  expect_no_message(f <- write_raster_file(terra::rast(src), out))
  expect_identical(f, out)
  expect_identical(terra::datatype(terra::rast(out)), "INT2S")
  expect_no_message(write_raster_file(src, out))
  expect_identical(terra::datatype(terra::rast(out)), "INT2S")
  # (fixture_file() lets terra truncate: 1.6 was written as 1)
  expect_equal(file_values(out), cover_values(c(0, 1, 2, 7)))

  # A given type is used, with no message; integers are rounded halves away
  # from zero, or truncated with round_int = FALSE; floats are not rounded
  expect_no_message(write_raster_file(cover, out, datatype = "INT1U"))
  expect_identical(terra::datatype(terra::rast(out)), "INT1U")
  expect_equal(file_values(out), cover_values(c(0, 2, 2, 7)))
  write_raster_file(cover, out, datatype = "INT1U", round_int = FALSE)
  expect_equal(file_values(out), cover_values(c(0, 1, 2, 7)))
  write_raster_file(cover, out, datatype = "FLT8S")
  expect_equal(file_values(out), cover_values(c(0.4, 1.6, 2.2, 7.25)))

  # Returned invisibly
  expect_invisible(write_raster_file(cover, out, datatype = "FLT4S"))
})

test_that("write_raster_file() writes several layers as named bands", {
  x <- fixture_features()
  out <- file.path(tempfile("write"), "sub", "deeper", "features.tif")

  # Missing folders are created; sp_a and sp_b are 0 and 1 but cover has
  # decimals, so the one file is FLT4S
  expect_message(f <- write_raster_file(x, out), "FLT4S")
  expect_identical(f, out)
  r <- terra::rast(out)
  expect_identical(names(r), c("sp_a", "sp_b", "cover"))
  expect_identical(unname(terra::datatype(r)), rep("FLT4S", 3))
  expect_true(on_template_grid(r[[1]]))
  expect_equal(layer_values(r), layer_values(x), tolerance = 1e-7)

  # Overwritten by default
  expect_message(write_raster_file(x[[c("sp_a", "sp_b")]], out), "INT1U")
  r <- terra::rast(out)
  expect_identical(names(r), c("sp_a", "sp_b"))
  expect_identical(unname(terra::datatype(r)), rep("INT1U", 2))
})

test_that("write_raster_file() checks its arguments before writing", {
  x <- fixture_features()
  # A relative path, so the errors are the same on every system
  folder <- tempfile("write")
  dir.create(folder)
  old <- setwd(folder)
  on.exit(setwd(old), add = TRUE)
  out <- "x.tif"

  expect_snapshot(error = TRUE, {
    write_raster_file(1, out)
  })
  expect_snapshot(error = TRUE, {
    write_raster_file(x, c("a.tif", "b.tif"))
  })
  expect_snapshot(error = TRUE, {
    write_raster_file(x, "")
  })
  expect_snapshot(error = TRUE, {
    write_raster_file(x, NULL)
  })
  expect_snapshot(error = TRUE, {
    write_raster_file(x, out, datatype = "INT1")
  })
  expect_snapshot(error = TRUE, {
    write_raster_file(x, out, round_int = NA)
  })
  expect_snapshot(error = TRUE, {
    write_raster_file(x, out, overwrite = "yes")
  })
  writeLines("a file", "a file")
  expect_snapshot(error = TRUE, {
    write_raster_file(x, "a file/x.tif")
  })
  src <- fixture_file(x, "features", "FLT4S")
  expect_snapshot(error = TRUE, {
    write_raster_file(src, src)
  })
  file.create(out)
  expect_snapshot(error = TRUE, {
    write_raster_file(x, out, overwrite = FALSE)
  })
  expect_identical(sort(list.files()), c("a file", "x.tif"))
  expect_identical(file.size(out), 0)
})

# convert_to_datatype() --------------------------------------------------

test_that("integer types round halves away from zero", {
  x <- c(0.5, 1.5, 2.5, -0.5, -1.5, -2.5, 0.49999999999999994, 0.7, -0.4)
  expect_identical(
    convert_to_datatype(x, "INT2S"),
    c(1L, 2L, 3L, -1L, -2L, -3L, 0L, 1L, 0L)
  )
  # Not base R's halves to even
  expect_false(identical(as.double(convert_to_datatype(x, "INT2S")), round(x)))
  # Large whole numbers are kept exactly; halves round away from zero
  big <- c(2^52 + 1, 2^53 - 1, -(2^52 + 1), 2^31 - 0.5, 1e9 + 0.5)
  expect_identical(
    convert_to_datatype(big, "INT8S"),
    c(2^52 + 1, 2^53 - 1, -(2^52 + 1), 2^31, 1e9 + 1)
  )
  # 2^31 - 0.5 rounds to 2^31, beyond INT4S
  expect_identical(
    convert_to_datatype(c(2^31 - 0.6, 2^31 - 0.5), "INT4S"),
    c(2147483647L, NA)
  )
})

test_that("round_int = FALSE cuts decimals off, after terra's range check", {
  x <- c(0.5, 1.9999999, 2.5, -0.5, -1.5, -0.7)
  expect_identical(
    convert_to_datatype(x, "INT2S", round_int = FALSE),
    c(0L, 1L, 2L, 0L, -1L, 0L)
  )
  # Unsigned: anything below 0 is NoData, even if cut off to 0
  expect_identical(
    convert_to_datatype(c(-0.4, 254.99, 255, 255.5), "INT1U", FALSE),
    c(NA, 254L, NA, NA)
  )
  # Signed: anything above the largest value is NoData, but values below
  # the smallest are cut off first
  expect_identical(
    convert_to_datatype(
      c(32767, 32767.4, -32767.9, -32768, -32768.5), "INT2S", FALSE
    ),
    c(32767L, NA, -32767L, NA, NA)
  )
  # With rounding, the same values
  expect_identical(
    convert_to_datatype(c(-0.4, 254.4, 254.5), "INT1U"),
    c(0L, 254L, NA)
  )
  expect_identical(
    convert_to_datatype(c(32767.4, -32767.4, -32767.5), "INT2S"),
    c(32767L, -32767L, NA)
  )
})

test_that("values a type cannot hold become NA", {
  limits <- list(
    INT1U = c(0, 254), INT2U = c(0, 65534), INT2S = c(-32767, 32767),
    INT4U = c(0, 4294967294), INT4S = c(-2147483647, 2147483647),
    INT8U = c(0, 2^64 - 2^12), INT8S = c(-2^63 + 2^10, 2^63 - 2^10)
  )
  # The next double beyond each end, which for the 64-bit types is the
  # NoData value or beyond it
  step <- list(
    INT1U = 1, INT2U = 1, INT2S = 1, INT4U = 1, INT4S = 1,
    INT8U = 2^11, INT8S = 2^11
  )
  for (datatype in names(limits)) {
    inside <- limits[[datatype]]
    outside <- inside + c(-1, 1) * step[[datatype]]
    expect_identical(
      as.double(
        convert_to_datatype(c(inside, outside, NA, NaN, Inf, -Inf), datatype)
      ),
      c(inside, NA, NA, NA, NA, NA, NA),
      label = datatype
    )
  }
})

test_that("FLT4S keeps single precision; FLT8S is unchanged", {
  x <- c(
    0.1, 1 / 3, 16777217, 3.4028234663852886e38, 3.4028235e38,
    3.4028235677973366e38, -1e39, 1e-40, 1e-46, Inf, -Inf, NA, NaN
  )
  expect_identical(
    convert_to_datatype(x, "FLT4S"),
    c(
      0.10000000149011612, 0.3333333432674408, 16777216,
      # Up to half a step beyond the largest float rounds to it
      3.4028234663852886e38, 3.4028234663852886e38, Inf, -Inf,
      9.9999461011147596e-41, 0, Inf, -Inf, NA, NA
    )
  )
  # round_int does not apply to float types
  expect_identical(
    convert_to_datatype(x, "FLT4S", round_int = FALSE),
    convert_to_datatype(x, "FLT4S")
  )
  expect_identical(
    convert_to_datatype(x, "FLT8S", round_int = TRUE),
    c(x[1:11], NA, NA)
  )
})

# Values that are awkward for some type: halves, values just inside and
# outside each type's range, NoData values, 64-bit edges, non-finite values
# and values beyond single precision. 2^63 and 2^64 are left out: terra's
# conversion of them to INT8S and INT8U is undefined in C++. Also left out,
# 3.4028235e38, just beyond the largest float: GDAL 3.10 writes it as Inf,
# later versions round it to the largest float (tested above).
awkward_values <- c(
  0, 0.5, 1.5, 2.5, -0.5, -1.5, -2.5, 0.49999999999999994,
  -0.49999999999999994, 0.7, -0.7, -0.4, -0.6, 1.9999999, 253.6, 254.4,
  254.5, 254.99, 255, 255.5, 65534.4, 65534.5, 65535, 32767.4, 32767.5,
  -32766.6, -32767.4, -32767.5, -32768, -32768.5, 2^31 - 1, 2^31 - 0.6,
  2^31 - 0.5, 2^31, -2^31 + 1, -2^31 + 0.5, -2^31, 2^32 - 2, 2^32 - 1.5,
  2^32 - 1, 2^52 + 1, 2^53 + 2, 2^63 - 2^10, 2^63 + 2^11, 2^64 - 2^12,
  2^64 - 2^11, 2^64 + 2^20, -2^63 + 2^10, -2^63, -2^63 - 2^11, NA, NaN,
  Inf, -Inf, 0.1, 1 / 3, 1e10, -1e10, 3.4028234663852886e38,
  3.4028235677973366e38, 3.5e38, -3.5e38, 1e-40, 1e-46, 16777217
)

for (datatype in terra_datatypes()) {
  test_that(paste("values match a real write and read as", datatype), {
    for (round_int in c(TRUE, FALSE)) {
      v <- awkward_values
      path <- tempfile(fileext = ".tif")
      written <- tryCatch(
        suppressWarnings(write_raster_file(
          row_raster(v), path,
          datatype = datatype, round_int = round_int
        )),
        error = function(e) NULL
      )
      if (is.null(written) && datatype %in% c("INT8U", "INT8S")) {
        skip(paste("terra or GDAL cannot write", datatype, "here"))
      }
      expect_identical(
        convert_to_datatype(v, datatype, round_int = round_int),
        file_values(path),
        label = paste(datatype, "round_int =", round_int)
      )
    }
  })
}

test_that("0.49999999999999994 is written as 0 on every platform", {
  # terra::round() rounds it up to 1 on Windows (#165)
  x <- c(0.49999999999999994, -0.49999999999999994, 0.5, -0.5)
  path <- write_raster_file(
    row_raster(x), tempfile(fileext = ".tif"),
    datatype = "INT2S"
  )
  expect_identical(file_values(path), c(0L, 0L, 1L, -1L))
  expect_identical(convert_to_datatype(x, "INT2S"), c(0L, 0L, 1L, -1L))
})

test_that("rasters round as vectors do, keeping infinities and names", {
  v <- c(
    0.49999999999999994, -0.49999999999999994, 0.5, -0.5, 1.5, -2.5,
    0.7, -0.4, 2^52 + 1, 2^63 + 2^11, NA
  )
  r <- c(row_raster(v), row_raster(rev(v)))
  names(r) <- c("a", "b")
  out <- round_half_away(r)
  expect_identical(names(out), c("a", "b"))
  expect_identical(terra::values(out)[, 1], round_half_away(v))
  expect_identical(terra::values(out)[, 2], round_half_away(rev(v)))
  inf <- round_half_away(row_raster(c(Inf, -Inf, 1.5)))
  expect_identical(terra::values(inf)[, 1], c(Inf, -Inf, 2))
})

test_that("a dgCMatrix keeps its shape and names and stores no zeros", {
  rij <- Matrix::sparseMatrix(
    i = c(1, 1, 2, 2, 3), j = c(1, 3, 2, 4, 4),
    x = c(0.3, 1.6, 2.5, NA, 0.49),
    dims = c(3, 4),
    dimnames = list(c("sp_a", "sp_b", "sp_c"), paste0("pu", 1:4))
  )
  out <- convert_to_datatype(rij, "INT1U")
  expect_s4_class(out, "dgCMatrix")
  expect_identical(dim(out), dim(rij))
  expect_identical(dimnames(out), dimnames(rij))
  # 0.3 and 0.49 become 0 and are dropped; NA is kept as a stored NA
  expect_identical(length(out@x), 3L)
  expect_false(any(out@x == 0, na.rm = TRUE))
  expected <- matrix(0, 3, 4, dimnames = dimnames(rij))
  expected["sp_a", "pu3"] <- 2
  expected["sp_b", "pu2"] <- 3
  expected["sp_b", "pu4"] <- NA
  expect_identical(as.matrix(out), expected)
  # The same values as converting the dense matrix, stored as doubles
  dense <- convert_to_datatype(as.matrix(rij), "INT1U")
  storage.mode(dense) <- "double"
  expect_identical(as.matrix(out), dense)
  # FLT8S changes nothing
  expect_identical(convert_to_datatype(rij, "FLT8S"), rij)
})

test_that("vectors and matrices keep their shape, names and attributes", {
  m <- matrix(c(1.5, 2.4, 300, -1), 2, dimnames = list(c("a", "b"), NULL))
  expect_identical(
    convert_to_datatype(m, "INT1U"),
    matrix(c(2L, 2L, NA, NA), 2, dimnames = list(c("a", "b"), NULL))
  )
  expect_identical(
    convert_to_datatype(c(a = 1.5, b = 2), "INT2U"),
    c(a = 2L, b = 2L)
  )
  # Integers or doubles by data type, as terra reads them from a file
  expect_identical(convert_to_datatype(c(1L, 2.5), "INT4U"), c(1, 3))
  expect_identical(convert_to_datatype(1L, "FLT4S"), 1)
  expect_identical(
    convert_to_datatype(c(1L, NA, 300L), "INT1U"),
    c(1L, NA, NA)
  )
  expect_identical(convert_to_datatype(numeric(), "FLT4S"), numeric())
  expect_identical(convert_to_datatype(numeric(), "INT1U"), integer())
})

test_that("convert_to_datatype() checks its arguments", {
  expect_snapshot(error = TRUE, {
    convert_to_datatype("1", "INT1U")
  })
  expect_snapshot(error = TRUE, {
    convert_to_datatype(factor(1), "INT1U")
  })
  expect_snapshot(error = TRUE, {
    convert_to_datatype(Matrix::Diagonal(2), "INT1U")
  })
  expect_snapshot(error = TRUE, {
    convert_to_datatype(1, "INT1")
  })
  expect_snapshot(error = TRUE, {
    convert_to_datatype(1, c("INT1U", "INT2U"))
  })
  expect_snapshot(error = TRUE, {
    convert_to_datatype(1, "INT1U", round_int = NA)
  })
})
