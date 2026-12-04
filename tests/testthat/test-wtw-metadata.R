# --- helpers ------------------------------------------------------------------

# A catalogue of NAT_DATA's columns, one row per element of the arguments,
# with values that do not matter here filled in.
meta_catalogue <- function(short_name, path = "themes/x",
                           category = "habitat", wtw_file_name = "",
                           legend_color = "cat_color",
                           legend_label = "cat_label", product_id = NULL) {
  n <- max(length(short_name), length(path), length(wtw_file_name))
  data.frame(
    product_id = if (is.null(product_id)) seq_len(n) else product_id,
    type = "theme",
    category = category,
    legend_name = paste("Legend", short_name),
    theme_group_name = "Group",
    short_name = short_name,
    file_name = "f.tif",
    path = path,
    prefix = "T_",
    wtw_file_name = wtw_file_name,
    legend_color = legend_color,
    legend_label = legend_label,
    unit = "km2",
    provenance = "national",
    visible = TRUE,
    hidden = FALSE,
    downloadable = TRUE,
    active = TRUE,
    stringsAsFactors = FALSE
  )
}

meta_layers <- function(file, subdir = "themes/x", n_values = 3, max = 9,
                        ...) {
  data.frame(
    file = file, subdir = subdir, n_values = n_values, max = max, ...,
    stringsAsFactors = FALSE
  )
}

# One non-species layer per row of `n_values` and `max`, all matched to one
# catalogue row with `short_name`.
meta_one <- function(short_name, n_values, max = 1, ...) {
  files <- paste0("L", seq_along(n_values), ".tif")
  catalogue <- meta_catalogue(
    rep(short_name, length(files)),
    wtw_file_name = files, ...
  )
  wtw_layer_metadata(
    meta_layers(files, n_values = n_values, max = max), catalogue, list()
  )
}

metadata_columns <- c(
  "Type", "Theme", "File", "Name", "Legend", "Values", "Color", "Labels",
  "Unit", "Provenance", "Visible", "Hidden", "Downloadable", "Goal"
)

# --- wtw-data-prep2 step 04 equivalence --------------------------------------

# wtw-data-prep2's step 04 fixture (tests/testthat/helper-fixtures.R on its
# branch sparse-data-exports): its catalogue, as fixture_catalogue() there.
prep2_catalogue <- function() {
  data.frame(
    product_id = 1:6,
    type = c("include", "theme", "theme", "weight", "exclude", "weight"),
    category = c(
      "protected", "species", "habitat", "carbon", "urban", "climate"
    ),
    legend_name = c(
      "Protected Areas", "ECCC SAR Critical Habitat", "Forest",
      "Carbon Storage", "Urban Areas", "Climate Refugia"
    ),
    theme_group_name = c("", "Critical Habitat", "Habitat", "", "", ""),
    short_name = c(
      "CPCAD", "ECCC_CH", "FOREST", "CARBON_S", "URBAN", "CLIMATE_R"
    ),
    ` file_name` = c(
      "Protected_fixture.tif", "eccc_ch.rds", "Forest_fixture_ha.tif",
      "Carbon_fixture_t.tif", "Urban_fixture.tif", "Climate_fixture.tif"
    ),
    path = c(
      "includes", "themes/species/eccc_ch", "themes/habitat",
      "weights/carbon", "excludes", "weights/climate"
    ),
    prefix = c("I_NAT_", "", "T_NAT_HABITAT_", "W_NAT_", "E_NAT_", "W_NAT_"),
    wtw_file_name = c(
      "I_NAT_Protected_fixture.tif", "", "T_NAT_HABITAT_Forest_fixture_ha.tif",
      "W_NAT_Carbon_fixture_t.tif", "E_NAT_Urban_fixture.tif",
      "W_NAT_Climate_fixture.tif"
    ),
    datatype = c("INT1U", "INT2U", "FLT4S", "FLT4S", "INT1U", "FLT4S"),
    legend_type = c(
      "manual", "continuous", "continuous", "continuous", "manual",
      "continuous"
    ),
    legend_color = c(
      "#00000000, #7fbc41", "Purples", "viridis", "YlOrBr",
      "#00000000, #7a7a7a", "magma"
    ),
    legend_label = c(
      "not included, included", "Non Habitat, Habitat", "", "",
      "not excluded, excluded", ""
    ),
    values = c("0, 1", "", "", "", "0, 1", ""),
    unit = c("km2", "ha", "ha", "tonnes", "km2", "index"),
    provenance = rep("national", 6),
    visible = c(TRUE, FALSE, FALSE, FALSE, TRUE, FALSE),
    hidden = rep(FALSE, 6),
    downloadable = rep(TRUE, 6),
    external = rep(TRUE, 6),
    active = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE),
    check.names = FALSE,
    stringsAsFactors = FALSE
  )
}

# Its species workbook's one sheet, as fixture_species_eccc_ch() there
prep2_species <- function() {
  list(ECCC_CH = data.frame(
    Source = "ECCC_CH",
    File = paste0("T_NAT_ECCC_CH_", c("SPA", "SPB", "SPC", "SPD"), ".tif"),
    COSEWIC_ID = c(101, 102, 103, 104),
    Theme = "SAR Critical Habitat (ECCC)",
    Sci_Name = c("Carex fixtura", "Braya fixtura", "Lotus fixtura", "Nulla"),
    Common_Name = c(
      "Fixture Sedge", "Fixture's Braya", "Fixture Lotus", "Absent Species"
    ),
    Threat = "END",
    Total_Km2 = c(10, 20, 30, 40),
    Protected_Km2 = c(1, 2, 3, 4),
    Pct_Protected = c(10, 10, 10, 10),
    Goal = c(1, 0.5, 0.25, 1),
    stringsAsFactors = FALSE
  ))
}

# The GeoTIFFs its steps 01 to 03 write, in step 04's list.files() order,
# with each one's distinct values and maximum over the planning units
# (values in its helper's expected_tifs())
prep2_layers <- function() {
  data.frame(
    file = c(
      "E_NAT_Urban_fixture.tif", "I_NAT_Protected_fixture.tif",
      "T_NAT_HABITAT_Forest_fixture_ha.tif", "T_NAT_ECCC_CH_SPA.tif",
      "T_NAT_ECCC_CH_SPB.tif", "T_NAT_ECCC_CH_SPC.tif",
      "W_NAT_Carbon_fixture_t.tif"
    ),
    subdir = c(
      "excludes", "includes", "themes/habitat",
      rep("themes/species/eccc_ch", 3), "weights/carbon"
    ),
    # values: 0 0 0 0 1 | 1 0 0 1 0 | 0.5 10.25 0 100 42.75 | 5 12 0 7 3 |
    # 4 0 0 0 0 | 2 2 2 2 2 | -1.5 2 4.5 8 16
    n_values = c(2, 2, 5, 5, 2, 1, 5),
    max = c(1, 1, 100, 12, 4, 2, 16),
    stringsAsFactors = FALSE
  )
}

# wtw-metadata.csv as wtw-data-prep2's step 04 (create_wtw_metadata()) wrote
# it for that fixture, captured once from its branch sparse-data-exports
prep2_wtw_metadata_lines <- function() {
  c(
    paste0(
      "\"Type\",\"Theme\",\"File\",\"Name\",\"Legend\",\"Values\",",
      "\"Color\",\"Labels\",\"Unit\",\"Provenance\",\"Visible\",",
      "\"Hidden\",\"Downloadable\",\"Goal\""
    ),
    paste0(
      "\"exclude\",\"\",\"E_NAT_Urban_fixture.tif\",\"Urban Areas\",",
      "\"manual\",\"0, 1\",\"#00000000, #7a7a7a\",",
      "\"not excluded, excluded\",\"km2\",\"national\",\"TRUE\",\"FALSE\",",
      "\"TRUE\",\"\""
    ),
    paste0(
      "\"include\",\"\",\"I_NAT_Protected_fixture.tif\",",
      "\"Protected Areas\",\"manual\",\"0, 1\",\"#00000000, #7fbc41\",",
      "\"not included, included\",\"km2\",\"national\",\"TRUE\",\"FALSE\",",
      "\"TRUE\",\"\""
    ),
    paste0(
      "\"theme\",\"Habitat\",\"T_NAT_HABITAT_Forest_fixture_ha.tif\",",
      "\"Forest\",\"continuous\",\"\",\"viridis\",\"\",\"ha\",",
      "\"national\",\"FALSE\",\"FALSE\",\"TRUE\",\"0.2\""
    ),
    paste0(
      "\"theme\",\"Critical Habitat\",\"T_NAT_ECCC_CH_SPA.tif\",",
      "\"Fixture Sedge\",\"continuous\",\"\",\"Purples\",",
      "\"Non Habitat, Habitat\",\"ha\",\"national\",\"FALSE\",\"FALSE\",",
      "\"TRUE\",\"1\""
    ),
    paste0(
      "\"theme\",\"Critical Habitat\",\"T_NAT_ECCC_CH_SPB.tif\",",
      "\"Fixture's Braya\",\"manual\",\"0,4\",\"#00000000, #756bb1\",",
      "\"Non Habitat, Habitat\",\"ha\",\"national\",\"FALSE\",\"FALSE\",",
      "\"TRUE\",\"0.5\""
    ),
    paste0(
      "\"theme\",\"Critical Habitat\",\"T_NAT_ECCC_CH_SPC.tif\",",
      "\"Fixture Lotus\",\"manual\",\"2\",\"#756bb1\",\"Habitat\",\"ha\",",
      "\"national\",\"FALSE\",\"FALSE\",\"TRUE\",\"0.25\""
    ),
    paste0(
      "\"weight\",\"\",\"W_NAT_Carbon_fixture_t.tif\",\"Carbon Storage\",",
      "\"continuous\",\"\",\"YlOrBr\",\"\",\"tonnes\",\"national\",",
      "\"FALSE\",\"FALSE\",\"TRUE\",\"\""
    )
  )
}

test_that("it writes wtw-data-prep2 step 04's wtw-metadata.csv byte for byte", {
  # wtw-data-prep2's step 04 writes wtw-metadata.csv with this function for
  # both output formats and relies on the file being the same as its old
  # create_wtw_metadata() wrote (ADR 0029, ADR 0031).
  path <- tempfile(fileext = ".csv")
  write_catalogue(prep2_catalogue(), path)
  catalogue <- read_natdata_metadata(dirname(path),
    file = basename(path), active_only = FALSE
  )

  x <- wtw_layer_metadata(prep2_layers(), catalogue, prep2_species())
  out <- tempfile(fileext = ".csv")
  utils::write.csv(x, out, row.names = FALSE)

  expect_identical(
    readBin(out, "raw", file.size(out)),
    text_bytes(prep2_wtw_metadata_lines())
  )

  # The sparse format passes the catalogue rows' product_id instead
  layers <- prep2_layers()
  layers$product_id <- c(5L, 1L, 3L, 2L, 2L, 2L, 4L)
  expect_identical(wtw_layer_metadata(layers, catalogue, prep2_species()), x)
})

# --- result shape ------------------------------------------------------------

test_that("it returns one character row per layer, in the order of layers", {
  x <- meta_one("A", n_values = c(3, 1, 2))
  expect_s3_class(x, "data.frame")
  expect_identical(names(x), metadata_columns)
  expect_true(all(vapply(x, is.character, logical(1))))
  expect_identical(x$File, c("L1.tif", "L2.tif", "L3.tif"))
  expect_identical(rownames(x), c("1", "2", "3"))

  catalogue <- meta_catalogue(c("A", "B"), wtw_file_name = c("a.tif", "b.tif"))
  x <- wtw_layer_metadata(
    meta_layers(c("b.tif", "a.tif", "b.tif")), catalogue, list()
  )
  expect_identical(x$File, c("b.tif", "a.tif", "b.tif"))
  expect_identical(x$Name, c("Legend B", "Legend A", "Legend B"))
})

test_that("no layers give an empty table with the 14 columns", {
  catalogue <- meta_catalogue("A")
  layers <- meta_layers(character(0), character(0), numeric(0), numeric(0))
  x <- wtw_layer_metadata(layers, catalogue, list())
  expect_identical(nrow(x), 0L)
  expect_identical(names(x), metadata_columns)
  expect_true(all(vapply(x, is.character, logical(1))))
  out <- tempfile(fileext = ".csv")
  utils::write.csv(x, out, row.names = FALSE)
  expect_identical(
    readLines(out),
    paste0("\"", metadata_columns, "\"", collapse = ",")
  )
})

test_that("catalogue columns are copied as text, NA kept", {
  catalogue <- meta_catalogue("A", wtw_file_name = "a.tif")
  catalogue$unit <- NA
  catalogue$visible <- FALSE
  catalogue$hidden <- NA
  catalogue$provenance <- "regional"
  x <- wtw_layer_metadata(meta_layers("a.tif"), catalogue, list())
  expect_identical(x$Type, "theme")
  expect_identical(x$Theme, "Group")
  expect_identical(x$Name, "Legend A")
  expect_identical(x$Unit, NA_character_)
  expect_identical(x$Provenance, "regional")
  expect_identical(x$Visible, "FALSE")
  expect_identical(x$Hidden, NA_character_)
  expect_identical(x$Downloadable, "TRUE")

  # NA is written as NA, as step 04 wrote it
  out <- tempfile(fileext = ".csv")
  utils::write.csv(x, out, row.names = FALSE)
  expect_identical(
    readLines(out)[2],
    paste0(
      "\"theme\",\"Group\",\"a.tif\",\"Legend A\",\"continuous\",\"\",",
      "\"cat_color\",\"cat_label\",NA,\"regional\",\"FALSE\",NA,\"TRUE\",",
      "\"0.2\""
    )
  )
})

# --- Legend and Values -------------------------------------------------------

test_that("Legend and Values follow the number of values and the maximum", {
  x <- meta_one(
    "A",
    n_values = c(0, 1, 1, 2, 2, 2, 3, 40),
    max = c(-Inf, 1, 1e5, 1, 4, 0.5, 1, 7.25)
  )
  expect_identical(
    x$Legend,
    c(rep("manual", 6), "continuous", "continuous")
  )
  expect_identical(
    x$Values,
    c("", "1", "1e+05", "0, 1", "0,4", "0,0.5", "", "")
  )
})

test_that("Values keep 15 significant digits, as step 04's c() did", {
  x <- meta_one("A", n_values = c(1, 2), max = c(1 / 3, 0.1 + 0.2))
  expect_identical(x$Values, c("0.333333333333333", "0,0.3"))
})

test_that("integer statistics give the same result as doubles", {
  x <- meta_one("A", n_values = 2L, max = 1L)
  expect_identical(x$Values, "0, 1")
})

# --- Color and Labels --------------------------------------------------------

test_that("Color and Labels follow step 04's tables by short name", {
  x <- meta_one("ECCC_CH", n_values = c(1, 2, 3, 0))
  expect_identical(
    x$Color,
    c("#756bb1", "#00000000, #756bb1", "cat_color", "cat_color")
  )
  expect_identical(x$Labels, c("Habitat", rep("cat_label", 3)))

  x <- meta_one("ECCC_SAR", n_values = c(1, 2, 3))
  expect_identical(x$Color, c("#fb9a99", "#00000000, #fb9a99", "cat_color"))
  expect_identical(x$Labels, c("Range", "cat_label", "cat_label"))

  x <- meta_one("NCC_SAR_AOH", n_values = c(1, 2, 3))
  expect_identical(x$Color, c("#da10ec", "#00000000, #da10ec", "cat_color"))
  expect_identical(x$Labels, c("Habitat", "cat_label", "cat_label"))

  x <- meta_one("CPCAD", n_values = c(1, 2, 3))
  expect_identical(x$Color, c("#7fbc41", "cat_color", "cat_color"))
  expect_identical(x$Labels, c("included", "cat_label", "cat_label"))

  x <- meta_one("KBA", n_values = c(1, 2, 3))
  expect_identical(x$Color, c("#1c9099", "cat_color", "cat_color"))
  expect_identical(x$Labels, c("KBA", "cat_label", "cat_label"))

  # Single-value colours and labels of the other short names
  expected <- list(
    IUCN_AMPH = c("#a6cee3", "Habitat"),
    IUCN_BIRD = c("#ff7f00", "Habitat"),
    IUCN_MAMM = c("#b15928", "Habitat"),
    IUCN_REPT = c("#b2df8a", "Habitat"),
    NSC_END = c("#4575b4", "Occurrence"),
    NSC_SAR = c("#d73027", "Occurrence"),
    NSC_SPP = c("#e6f598", "Occurrence"),
    NCC_SDM = c("#ecde10", "Habitat")
  )
  for (s in names(expected)) {
    x <- meta_one(s, n_values = c(1, 2, 3))
    expect_identical(x$Color, c(expected[[s]][1], "cat_color", "cat_color"))
    expect_identical(x$Labels, c(expected[[s]][2], "cat_label", "cat_label"))
  }
})

test_that("other short names and NAT_DATA's bird rows keep the catalogue's", {
  # The table has IUCN_BIRD, as step 04's had; NAT_DATA's bird rows are
  # IUCN_BIRD_S1 to _S3, so they fall through, as in step 04.
  for (s in c("FOREST", "IUCN_BIRD_S1", NA)) {
    x <- meta_one(s, n_values = c(1, 2, 3))
    expect_identical(x$Color, rep("cat_color", 3))
    expect_identical(x$Labels, rep("cat_label", 3))
  }
  x <- meta_one("FOREST", n_values = 1, legend_color = NA, legend_label = NA)
  expect_identical(x$Color, NA_character_)
  expect_identical(x$Labels, NA_character_)
})

test_that("legends can be changed", {
  legends <- wtw_metadata_legends()
  legends$color_1[legends$short_name == "KBA"] <- "#000000"
  legends <- rbind(
    legends,
    data.frame(
      short_name = "FOREST", color_1 = NA, label_1 = "Forest",
      color_2 = "#00000000, #00ff00", label_2 = "no, yes"
    )
  )
  files <- paste0("L", 1:4, ".tif")
  catalogue <- meta_catalogue(
    c("KBA", "KBA", "FOREST", "FOREST"),
    wtw_file_name = files
  )
  x <- wtw_layer_metadata(
    meta_layers(files, n_values = c(1, 2, 1, 2)), catalogue, list(),
    legends = legends
  )
  expect_identical(
    x$Color,
    c("#000000", "cat_color", "cat_color", "#00000000, #00ff00")
  )
  expect_identical(x$Labels, c("KBA", "cat_label", "Forest", "no, yes"))
})

test_that("wtw_metadata_legends() is step 04's table", {
  x <- wtw_metadata_legends()
  expect_identical(
    names(x),
    c("short_name", "color_1", "label_1", "color_2", "label_2")
  )
  expect_identical(nrow(x), 13L)
  expect_false(anyDuplicated(x$short_name) > 0)
  expect_true(all(is.na(x$label_2)))
  expect_identical(
    x$short_name[!is.na(x$color_2)],
    c("ECCC_CH", "ECCC_SAR", "NCC_SAR_AOH")
  )
})

# --- Goal --------------------------------------------------------------------

test_that("goals come from the species sheet, 0.2 for habitat, else empty", {
  catalogue <- rbind(
    meta_catalogue("HAB", wtw_file_name = "h.tif", category = "habitat"),
    meta_catalogue("W", wtw_file_name = "w.tif", category = "carbon"),
    meta_catalogue("NONE", wtw_file_name = "n.tif", category = NA),
    meta_catalogue(
      "SP", "themes/species/sp",
      category = "species", product_id = 4L
    )
  )
  species <- list(SP = data.frame(
    File = c("s1.tif", "s2.tif"), Common_Name = c("One", "Two"),
    Goal = c(1 / 3, NA)
  ))
  layers <- meta_layers(
    c("h.tif", "w.tif", "n.tif", "s1.tif", "s2.tif"),
    subdir = c("themes/x", "themes/x", "themes/x", rep("themes/species/sp", 2))
  )
  x <- wtw_layer_metadata(layers, catalogue, species)
  expect_identical(
    x$Goal,
    c("0.2", "", "", "0.333333333333333", NA)
  )
  expect_identical(
    x$Name,
    c("Legend HAB", "Legend W", "Legend NONE", "One", "Two")
  )

  # Other goals by category; species still from the sheet
  x <- wtw_layer_metadata(
    layers, catalogue, species,
    goals = c(carbon = "0.1", species = "9")
  )
  expect_identical(x$Goal, c("", "0.1", "", "0.333333333333333", NA))
  x <- wtw_layer_metadata(layers, catalogue, species, goals = character(0))
  expect_identical(x$Goal[1:3], c("", "", ""))
})

# --- catalogue rows ----------------------------------------------------------

test_that("bird layers get their season's catalogue row", {
  catalogue <- rbind(
    meta_catalogue(
      paste0("IUCN_BIRD_S", 1:3), "themes/species/iucn_bird",
      category = "species"
    ),
    meta_catalogue(
      "IUCN_AMPH", "themes/species/iucn_amph",
      category = "species", product_id = 4L
    )
  )
  catalogue$unit <- c("s1", "s2", "s3", "amph")
  files <- c(
    "T_NAT_IUCN_BIRD_Acanthis_flammea_2_aoh.tif",
    "T_NAT_IUCN_BIRD_Acanthis_flammea_1_aoh.tif",
    "T_NAT_IUCN_BIRD_Anas_acuta_3_aoh.tif"
  )
  species <- list(
    IUCN_BIRD = data.frame(
      File = files, Common_Name = c("Redpoll 2", "Redpoll 1", "Pintail"),
      Goal = c(0.5, 0.25, 1)
    ),
    IUCN_AMPH = data.frame(
      File = "T_NAT_IUCN_AMPH_Acris_crepitans_aoh.tif",
      Common_Name = "Frog", Goal = 0.75
    )
  )
  layers <- meta_layers(
    c(files, "T_NAT_IUCN_AMPH_Acris_crepitans_aoh.tif"),
    subdir = c(rep("themes/species/iucn_bird", 3), "themes/species/iucn_amph")
  )
  x <- wtw_layer_metadata(layers, catalogue, species)
  expect_identical(x$Unit, c("s2", "s1", "s3", "amph"))
  expect_identical(x$Name, c("Redpoll 2", "Redpoll 1", "Pintail", "Frog"))
  expect_identical(x$Goal, c("0.5", "0.25", "1", "0.75"))

  # A bird file with no season, or a season with no row
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("T_NAT_IUCN_BIRD_Anas.tif", "themes/species/iucn_bird"),
      catalogue, species
    ),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("T_NAT_IUCN_BIRD_Anas_4_aoh.tif", "themes/species/iucn_bird"),
      catalogue, species
    ),
    error = TRUE
  )
})

test_that("species folders match before wtw_file_name", {
  # A species layer whose file name is also a wtw_file_name elsewhere
  catalogue <- rbind(
    meta_catalogue("HAB", wtw_file_name = "T_x.tif"),
    meta_catalogue(
      "SP", "themes/species",
      category = "species", product_id = 2L
    )
  )
  species <- list(SPECIES = data.frame(
    File = "T_x.tif", Common_Name = "Species x", Goal = 1
  ))
  x <- wtw_layer_metadata(
    meta_layers("T_x.tif", c("themes/species", "themes/x")),
    catalogue, species
  )
  expect_identical(x$Name, c("Species x", "Legend HAB"))
  expect_identical(x$Goal, c("1", "0.2"))
})

test_that("product_id picks the catalogue row directly", {
  catalogue <- meta_catalogue(
    c("A", "B"),
    wtw_file_name = c("a.tif", "b.tif"), product_id = c(10L, 20L)
  )
  layers <- meta_layers(
    c("a.tif", "a.tif", "b.tif"),
    product_id = c(20, NA, 20)
  )
  x <- wtw_layer_metadata(layers, catalogue, list())
  expect_identical(x$Name, c("Legend B", "Legend A", "Legend B"))

  # Its species row is in the sheet of its own path
  catalogue <- meta_catalogue(
    "SP", "themes/species/sp",
    category = "species", product_id = 7L
  )
  species <- list(SP = data.frame(File = "s.tif", Common_Name = "S", Goal = 1))
  x <- wtw_layer_metadata(
    meta_layers("s.tif", subdir = NA, product_id = 7L), catalogue, species
  )
  expect_identical(x$Name, "S")

  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("s.tif", product_id = 8L), catalogue, species
    ),
    error = TRUE
  )
})

test_that("the bundled example files give the expected metadata", {
  skip_if_not_installed("readxl")
  natdata_dir <- system.file("extdata", "natdata", package = "constechr")
  catalogue <- read_natdata_metadata(natdata_dir, active_only = FALSE)
  species <- read_natdata_species_metadata(natdata_dir)
  layers <- meta_layers(
    c("T_sp_a.tif", "T_sp_b.tif", "T_cover.tif", "T_cover.tif", "W_cover.tif"),
    subdir = c(rep("themes/species", 3), rep("themes/habitat", 2)),
    n_values = c(2, 1, 5, 5, 5), max = c(1, 1, 7.25, 7.25, 7.25)
  )
  x <- wtw_layer_metadata(layers, catalogue, species)
  expect_identical(
    x$Name,
    c("Alpha", "Beta's", "Cover, plant", "Fixture cover", "Fixture cover")
  )
  expect_identical(x$Type, c(rep("theme", 4), "weight"))
  expect_identical(x$Values, c("0, 1", "1", "", "", ""))
  expect_identical(
    x$Color,
    c(rep("#00000000, #a6cee3", 3), "Greens", "Blues")
  )
  expect_identical(
    x$Goal,
    c("0.25", "1", "0.333333333333333", "0.2", "0.2")
  )
})

# --- errors ------------------------------------------------------------------

test_that("layers with no catalogue or species row are errors naming them", {
  catalogue <- rbind(
    meta_catalogue("A", wtw_file_name = "a.tif"),
    meta_catalogue("A2", wtw_file_name = "a.tif"),
    meta_catalogue(
      "SP", "themes/species/sp",
      category = "species", product_id = 3L
    )
  )
  species <- list(SP = data.frame(
    File = c("s.tif", "d.tif", "d.tif"), Common_Name = "x", Goal = 1
  ))
  expect_snapshot(
    wtw_layer_metadata(meta_layers("z.tif"), catalogue, species),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(meta_layers("a.tif"), catalogue, species),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("m.tif", "themes/species/sp"), catalogue, species
    ),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("d.tif", "themes/species/sp"), catalogue, species
    ),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("s.tif", "themes/species/sp"), catalogue, list()
    ),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("s.tif", "themes/species/sp"), catalogue,
      list(SP = data.frame(File = "s.tif"))
    ),
    error = TRUE
  )
})

test_that("arguments are checked", {
  catalogue <- meta_catalogue("A", wtw_file_name = "a.tif")
  expect_snapshot(
    wtw_layer_metadata("a.tif", catalogue, list()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(data.frame(file = "a.tif"), catalogue, list()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(meta_layers(NA_character_), catalogue, list()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(meta_layers("a.tif", subdir = 1), catalogue, list()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(meta_layers("a.tif", n_values = 1.5), catalogue, list()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(meta_layers("a.tif", max = "1"), catalogue, list()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(meta_layers("a.tif"), catalogue["type"], list()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(meta_layers("a.tif"), "catalogue", list()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(meta_layers("a.tif"), catalogue, data.frame()),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("a.tif"), catalogue, list(),
      legends = wtw_metadata_legends()[1:2]
    ),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("a.tif"), catalogue, list(),
      legends = wtw_metadata_legends()[c(1, 1), ]
    ),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("a.tif"), catalogue, list(),
      goals = c("0.2")
    ),
    error = TRUE
  )
  expect_snapshot(
    wtw_layer_metadata(
      meta_layers("a.tif"), catalogue, list(),
      goals = c(habitat = 0.2)
    ),
    error = TRUE
  )
})
