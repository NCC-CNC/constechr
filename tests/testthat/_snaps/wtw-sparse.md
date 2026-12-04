# names must be unique across groups

    Code
      extract_wtw_natdata_sparse(natdata, project, aoi_raster = NULL, layers = layers[
        2:3, ], progress = NULL)
    Condition
      Error in `extract_wtw_natdata_sparse()`:
      ! Feature names must be unique, but GeoTIFF layers in `layers` repeat "T_cover".
      i Give the layers different prefix values, or remove the repeated rows.

# overwrite replaces files, or stops before reading a layer

    Code
      extract_wtw_natdata_sparse(natdata, project, aoi_raster = NULL, layers = layers,
        overwrite = FALSE, progress = function(...) calls <<- calls + 1)
    Condition
      Error in `extract_wtw_natdata_sparse()`:
      ! `overwrite` is `FALSE`, but files to write already exist.
      x '<path>', '<path>', '<path>', '<path>', and '<path>'

# extract_wtw_natdata_sparse() gives clear errors

    Code
      run(natdata_dir = 1)
    Condition
      Error:
      ! `natdata_dir` must be a single folder path, not a number.
    Code
      run(project_dir = c("a", "b"))
    Condition
      Error:
      ! `project_dir` must be a single folder path, not a character vector.
    Code
      run(rij_dir = "/abs/rij")
    Condition
      Error:
      ! `rij_dir` must be a path relative to `project_dir`, not '/abs/rij'.
    Code
      run(round_int = NA)
    Condition
      Error:
      ! `round_int` must be `TRUE` or `FALSE`, not `NA`.
    Code
      run(max_values = -1)
    Condition
      Error:
      ! `max_values` must be a single whole number, 0 or more, or `Inf`, not -1.
    Code
      run(overwrite = "yes")
    Condition
      Error:
      ! `overwrite` must be `TRUE` or `FALSE`, not a string.
    Code
      run(progress = "yes")
    Condition
      Error:
      ! `progress` must be `NULL` or a function, not a string.
    Code
      run(aoi_raster = "no_such_pu.tif")
    Condition
      Error:
      ! `aoi_raster` must be an existing file or `NULL`; 'no_such_pu.tif' does not exist.
      i Write the project's planning units with `create_wtw_planning_units()` first, or use `aoi_raster = NULL` for national inputs.
    Code
      run(layers = "features.rds")
    Condition
      Error:
      ! `layers` must be a data frame of layers, not a string.
      i `read_natdata_metadata()` returns a NAT_DATA catalogue.
    Code
      run(template_file = "")
    Condition
      Error:
      ! `template_file` must be a single file path relative to `natdata_dir`, not `""`.

---

    Code
      run(layers = bad_type)
    Condition
      Error:
      ! The datatype column of `layers` must hold terra's data types.
      x Not allowed: "INT3U".
      i Use "INT1U", "INT2U", "INT2S", "INT4U", "INT4S", "INT8U", "INT8S", "FLT4S", or "FLT8S".

---

    Code
      run(layers = bad_prefix)
    Condition
      Error:
      ! The prefix column of `layers` must not contain characters not allowed in file names.
      x Not allowed: "T:".

