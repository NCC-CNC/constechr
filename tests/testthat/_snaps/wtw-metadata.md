# bird layers get their season's catalogue row

    Code
      wtw_layer_metadata(meta_layers("T_NAT_IUCN_BIRD_Anas.tif",
        "themes/species/iucn_bird"), catalogue, species)
    Condition
      Error in `wtw_layer_metadata()`:
      ! Layer 'T_NAT_IUCN_BIRD_Anas.tif' in 'themes/species/iucn_bird' must match one row of `catalogue`.
      x 3 rows share species folder 'themes/species/iucn_bird', and the file name has no season (a number between underscores) to choose one.

---

    Code
      wtw_layer_metadata(meta_layers("T_NAT_IUCN_BIRD_Anas_4_aoh.tif",
        "themes/species/iucn_bird"), catalogue, species)
    Condition
      Error in `wtw_layer_metadata()`:
      ! Layer 'T_NAT_IUCN_BIRD_Anas_4_aoh.tif' in 'themes/species/iucn_bird' must match one row of `catalogue`.
      x No row for species folder 'themes/species/iucn_bird' with short_name "IUCN_BIRD_S4" was found.

# product_id picks the catalogue row directly

    Code
      wtw_layer_metadata(meta_layers("s.tif", product_id = 8L), catalogue, species)
    Condition
      Error in `wtw_layer_metadata()`:
      ! Layer 's.tif' in 'themes/x' must match one row of `catalogue`.
      x No row with product_id 8 was found.

# layers with no catalogue or species row are errors naming them

    Code
      wtw_layer_metadata(meta_layers("z.tif"), catalogue, species)
    Condition
      Error in `wtw_layer_metadata()`:
      ! Layer 'z.tif' in 'themes/x' must match one row of `catalogue`.
      x No row with wtw_file_name "z.tif" was found.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif"), catalogue, species)
    Condition
      Error in `wtw_layer_metadata()`:
      ! Layer 'a.tif' in 'themes/x' must match one row of `catalogue`.
      x 2 rows with wtw_file_name "a.tif" were found.

---

    Code
      wtw_layer_metadata(meta_layers("m.tif", "themes/species/sp"), catalogue,
      species)
    Condition
      Error in `wtw_layer_metadata()`:
      ! Species layer 'm.tif' in 'themes/species/sp' must match one row of sheet "SP" of `species`.
      x 0 rows with File "m.tif" were found.

---

    Code
      wtw_layer_metadata(meta_layers("d.tif", "themes/species/sp"), catalogue,
      species)
    Condition
      Error in `wtw_layer_metadata()`:
      ! Species layer 'd.tif' in 'themes/species/sp' must match one row of sheet "SP" of `species`.
      x 2 rows with File "d.tif" were found.

---

    Code
      wtw_layer_metadata(meta_layers("s.tif", "themes/species/sp"), catalogue, list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! Species layer 's.tif' in 'themes/species/sp' needs the sheet "SP" in `species`.
      i `species` has no sheets.

---

    Code
      wtw_layer_metadata(meta_layers("s.tif", "themes/species/sp"), catalogue, list(
        SP = data.frame(File = "s.tif")))
    Condition
      Error in `wtw_layer_metadata()`:
      ! Sheet "SP" of `species` must have File, Common_Name and Goal columns; Common_Name and Goal are missing.

# arguments are checked

    Code
      wtw_layer_metadata("a.tif", catalogue, list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! `layers` must be a data frame, not a string.

---

    Code
      wtw_layer_metadata(data.frame(file = "a.tif"), catalogue, list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! `layers` must have file, subdir, n_values, and max columns.
      x Missing: subdir, n_values, and max.

---

    Code
      wtw_layer_metadata(meta_layers(NA_character_), catalogue, list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! file in `layers` must hold non-empty file names, with no `NA`.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif", subdir = 1), catalogue, list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! subdir in `layers` must hold folder paths (strings).

---

    Code
      wtw_layer_metadata(meta_layers("a.tif", n_values = 1.5), catalogue, list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! n_values in `layers` must hold whole numbers of 0 or more, with no `NA`.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif", max = "1"), catalogue, list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! max in `layers` must hold numbers.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif"), catalogue["type"], list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! `catalogue` must have the NAT_DATA catalogue's columns.
      x Missing: category, legend_name, theme_group_name, short_name, path, wtw_file_name, legend_color, legend_label, unit, provenance, visible, hidden, and downloadable.
      i Read it with `read_natdata_metadata(natdata_dir, active_only = FALSE)`.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif"), "catalogue", list())
    Condition
      Error in `wtw_layer_metadata()`:
      ! `catalogue` must be a data frame, not a string.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif"), catalogue, data.frame())
    Condition
      Error in `wtw_layer_metadata()`:
      ! `species` must be a named list of data frames, one per sheet.
      i Read it with `read_natdata_species_metadata()`.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif"), catalogue, list(), legends = wtw_metadata_legends()[
        1:2])
    Condition
      Error in `wtw_layer_metadata()`:
      ! `legends` must be a data frame with short_name, color_1, label_1, color_2, and label_2 columns.
      i See `wtw_metadata_legends()`.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif"), catalogue, list(), legends = wtw_metadata_legends()[
        c(1, 1), ])
    Condition
      Error in `wtw_layer_metadata()`:
      ! short_name in `legends` must be unique; "ECCC_CH" is repeated.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif"), catalogue, list(), goals = c("0.2"))
    Condition
      Error in `wtw_layer_metadata()`:
      ! `goals` must be a character vector named by catalogue category, with unique names, such as `c(habitat = "0.2")`.

---

    Code
      wtw_layer_metadata(meta_layers("a.tif"), catalogue, list(), goals = c(habitat = 0.2))
    Condition
      Error in `wtw_layer_metadata()`:
      ! `goals` must be a character vector named by catalogue category, with unique names, such as `c(habitat = "0.2")`.

