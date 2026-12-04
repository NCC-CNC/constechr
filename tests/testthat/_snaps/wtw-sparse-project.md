# goal_decimals is checked

    Code
      run(-1)
    Condition
      Error in `write_wtw_sparse_project()`:
      ! `goal_decimals` must be a whole number of 0 or more, `NULL` or `Inf`, not -1.
    Code
      run(2.5)
    Condition
      Error in `write_wtw_sparse_project()`:
      ! `goal_decimals` must be a whole number of 0 or more, `NULL` or `Inf`, not 2.5.
    Code
      run(NA)
    Condition
      Error in `write_wtw_sparse_project()`:
      ! `goal_decimals` must be a whole number of 0 or more, `NULL` or `Inf`, not `NA`.
    Code
      run(c(3, 7))
    Condition
      Error in `write_wtw_sparse_project()`:
      ! `goal_decimals` must be a whole number of 0 or more, `NULL` or `Inf`, not a double vector.
    Code
      run("7")
    Condition
      Error in `write_wtw_sparse_project()`:
      ! `goal_decimals` must be a whole number of 0 or more, `NULL` or `Inf`, not a string.

# checks 1 to 3 and the other metadata checks stop

    Code
      run(extra)
    Condition
      Error in `write_wtw_sparse_project()`:
      ! Check 1: a row of `metadata` names a file that is not a layer of `rij_dir`'s 'layers.csv':
      x Row 9: missing.tif (Name: Layer T_sp_c, Type: theme)

---

    Code
      run(sparse_metadata()[-4, ])
    Condition
      Error in `write_wtw_sparse_project()`:
      ! Check 2: a layer of `rij_dir`'s 'layers.csv' has no row in `metadata`:
      x W_carbon.tif

---

    Code
      run(bad_type)
    Condition
      Error in `write_wtw_sparse_project()`:
      ! Check 3: Type must be one of "theme", "include", "weight", or "exclude".
      x Row 4: W_carbon.tif (Name: Layer W_carbon, Type: feature)
      x Row 5: W_neg.tif (Name: Layer W_neg, Type: NA)

---

    Code
      run(sparse_metadata()[c(1:8, 8), ])
    Condition
      Error in `write_wtw_sparse_project()`:
      ! `metadata` must have one row per layer, but rows repeat a File:
      x Row 8: E_low.tif (Name: Layer E_low, Type: exclude)
      x Row 9: E_low.tif (Name: Layer E_low, Type: exclude)

---

    Code
      run(bad_goal)
    Condition
      Error in `write_wtw_sparse_project()`:
      ! Goal must be a number or empty.
      x Row 1: T_sp_c.tif (Name: Layer T_sp_c, Type: theme): Goal 'high'

---

    Code
      run(sparse_metadata()[-14])
    Condition
      Error in `write_wtw_sparse_project()`:
      ! `metadata` must have the columns of `wtw_layer_metadata()`.
      x Missing column: Goal.

# names repeated by the theme rename stop

    Code
      write_wtw_sparse_project(project, metadata)
    Condition
      Error in `write_wtw_sparse_project()`:
      ! Layer names must be unique, but renaming themes (replacing `.` with `_`) repeats "T_sp_a".
      i Rename the layers in NAT_DATA, or change the Type of one of them in `metadata`.

# arguments and inputs are checked

    Code
      run(project_dir = 1)
    Condition
      Error:
      ! `project_dir` must be a single folder path, not a number.
    Code
      run(metadata = 1)
    Condition
      Error:
      ! `metadata` must be a path to a CSV file or a data frame, not a number.
    Code
      run(rij_dir = "/abs/rij")
    Condition
      Error:
      ! `rij_dir` must be a path relative to `project_dir`, not '/abs/rij'.
    Code
      run(output_dir = NA)
    Condition
      Error:
      ! `output_dir` must be a single folder path, not `NA`.
    Code
      run(output_dir = "RIJ")
    Condition
      Error:
      ! `rij_dir` and `output_dir` must name different files.
    Code
      run(overwrite = "yes")
    Condition
      Error:
      ! `overwrite` must be `TRUE` or `FALSE`, not a string.

