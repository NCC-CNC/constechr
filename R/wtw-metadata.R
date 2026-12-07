#' Where To Work layer metadata from layer statistics
#'
#' Builds the rows of a Where To Work (WTW) project's `wtw-metadata.csv`, one
#' per layer: its type, theme, name, legend, values, colours, labels, unit,
#' provenance, visibility and goal. They come from the NAT_DATA catalogue,
#' the species spreadsheet and each layer's number of distinct values and
#' maximum over the planning units. These are the rules of wtw-data-prep2's
#' step 04 (`create_wtw_metadata()`). They work on statistics, not on files,
#' so the standard format (statistics read from its GeoTIFFs) and the sparse
#' format (statistics from its rij matrices, [rij_layer_stats()]) write the
#' same file for the same layers (ADR 0031).
#'
#' @param layers The layers: a data frame with one row per layer and the
#'   columns:
#'   - `file`: the layer's GeoTIFF file name in the standard format, such as
#'     `"T_NAT_ECCC_CH_END_COSEWIC_277.tif"` (non-empty strings);
#'   - `subdir`: its folder, the catalogue's `path`, such as
#'     `"themes/species/eccc_ch"` (strings; `NA` is read as `""`);
#'   - `n_values`: the number of distinct values over the planning units,
#'     zeros included (whole numbers, 0 or more, not `NA`);
#'   - `max`: the largest value over the planning units (numbers);
#'   - `product_id` (optional): the catalogue row's `product_id`, which
#'     picks it directly; where it is missing or `NA`, the row is matched
#'     from `file` and `subdir` (see "Method").
#'
#'   `n_values` and `max` are the statistics [rij_layer_stats()] returns,
#'   and those of `terra::as.data.frame(na.rm = TRUE)` of the layer's
#'   GeoTIFF. Other columns are ignored.
#' @param catalogue The NAT_DATA catalogue, every row:
#'   `read_natdata_metadata(natdata_dir, active_only = FALSE)`. It needs the
#'   columns `type`, `category`, `legend_name`, `theme_group_name`,
#'   `short_name`, `path`, `wtw_file_name`, `legend_color`, `legend_label`,
#'   `unit`, `provenance`, `visible`, `hidden` and `downloadable`, and
#'   `product_id` when `layers` has it.
#' @param species The species spreadsheet: a named list of data frames, one
#'   per sheet, as [read_natdata_species_metadata()] returns. A species
#'   layer's sheet needs the columns `File`, `Common_Name` and `Goal`. Only
#'   used for species layers, so `list()` will do when there are none.
#' @param legends The colours and labels of layers with one or two distinct
#'   values, by catalogue `short_name`: a data frame with the columns
#'   `short_name`, `color_1`, `label_1`, `color_2` and `label_2` (strings,
#'   `NA` for the catalogue's own). The default, [wtw_metadata_legends()],
#'   is wtw-data-prep2's table.
#' @param goals The goals of layers other than species, by catalogue
#'   `category`: a named character vector. The default,
#'   `c(habitat = "0.2")`, is wtw-data-prep2's: a goal of 0.2 for habitat
#'   layers and none (`""`) for the rest. Species goals always come from
#'   the species spreadsheet.
#'
#' @section Method:
#' **Catalogue row.** Each layer gets one row of `catalogue`:
#' 1. with a `product_id`, the row with that `product_id`;
#' 2. otherwise, if rows whose `category` is `"species"` have the layer's
#'    `subdir` as their `path`, a species layer: the one such row, or, when
#'    several share the folder (NAT_DATA's IUCN birds, one row per season),
#'    the one whose `short_name` is the folder name upper-cased, `"_S"` and
#'    the season, the first number between underscores in `file` (so
#'    `T_NAT_IUCN_BIRD_Acanthis_flammea_2_aoh.tif` in
#'    `themes/species/iucn_bird` gets `IUCN_BIRD_S2`);
#' 3. otherwise, the row whose `wtw_file_name` is `file`.
#'
#' A layer with no catalogue row, or more than one, is an error naming it.
#'
#' **Species row.** A layer whose catalogue row has `category` `"species"`
#' takes its name and goal from the species spreadsheet: the sheet named
#' after the last folder of the row's `path`, upper-cased (`eccc_ch` gives
#' `ECCC_CH`), and its row whose `File` is `file`. A missing sheet, or no
#' row or several, is an error naming the layer.
#'
#' **Columns**, as character, with `n` the layer's `n_values` and `max` its
#' maximum:
#' - `Type`, `Theme`, `Unit`, `Provenance`, `Visible`, `Hidden` and
#'   `Downloadable`: the catalogue's `type`, `theme_group_name`, `unit`,
#'   `provenance`, `visible`, `hidden` and `downloadable`.
#' - `File`: `file`.
#' - `Name`: the species row's `Common_Name` for species, otherwise the
#'   catalogue's `legend_name`.
#' - `Legend`: `"continuous"` if `n` is more than 2, otherwise `"manual"`.
#' - `Values`: `"0, 1"` if `n` is 2 and `max` is 1; `"0,<max>"` (no space)
#'   if `n` is 2 otherwise; `max` if `n` is 1; otherwise `""`.
#' - `Color` and `Labels`: for `n` of 1 or 2, `legends`' `color_<n>` and
#'   `label_<n>` for the catalogue's `short_name`; otherwise, or where that
#'   is `NA` or the `short_name` is not in `legends`, the catalogue's
#'   `legend_color` and `legend_label`.
#' - `Goal`: for species, the species row's `Goal`; otherwise `goals` for
#'   the catalogue's `category`, or `""` for a category not in it.
#'
#' Values are turned into text with [as.character()]: numbers with up to 15
#' significant digits (`0.25`, `1e+05`), logicals as `"TRUE"` and
#' `"FALSE"`, and `NA` stays `NA` (written as `NA` by [utils::write.csv()]).
#' Nothing is rounded or trimmed.
#'
#' Written with `utils::write.csv(x, path, row.names = FALSE)`, the result
#' is the file wtw-data-prep2's step 04 writes for the same layers in the
#' same order, byte for byte. Intended changes from it: layers come from a
#' table rather than the files in `tifs/`, a `product_id` can pick the
#' catalogue row, species folders are not named one by one, and a layer
#' with no catalogue or species row is an error naming it.
#'
#' @return A data frame with one row per layer, in the order of `layers`,
#'   and the character columns `Type`, `Theme`, `File`, `Name`, `Legend`,
#'   `Values`, `Color`, `Labels`, `Unit`, `Provenance`, `Visible`, `Hidden`,
#'   `Downloadable` and `Goal`. Row names are `1` to the number of rows.
#'   Nothing is written.
#'
#' @family wtw
#' @seealso [read_natdata_metadata()] and [read_natdata_species_metadata()]
#'   for `catalogue` and `species`; [rij_layer_stats()] for the statistics.
#' @export
#'
#' @examples
#' # A small NAT_DATA-like folder: a catalogue and a species spreadsheet
#' natdata_dir <- system.file("extdata", "natdata", package = "constechr")
#' catalogue <- read_natdata_metadata(natdata_dir, active_only = FALSE)
#'
#' # Statistics of five layers, as step 03 would write them: three species
#' # (features.rds) and the cover layer as a theme and a weight
#' layers <- data.frame(
#'   file = c(
#'     "T_sp_a.tif", "T_sp_b.tif", "T_cover.tif", "T_cover.tif",
#'     "W_cover.tif"
#'   ),
#'   subdir = c(rep("themes/species", 3), rep("themes/habitat", 2)),
#'   n_values = c(2, 1, 5, 5, 5),
#'   max = c(1, 1, 7.25, 7.25, 7.25)
#' )
#'
#' if (requireNamespace("readxl", quietly = TRUE)) {
#'   species <- read_natdata_species_metadata(natdata_dir)
#'   metadata <- wtw_layer_metadata(layers, catalogue, species)
#'   metadata[c("File", "Name", "Legend", "Values", "Color", "Goal")]
#'
#'   # Written as wtw-data-prep2's step 04 writes wtw-metadata.csv
#'   path <- file.path(tempdir(), "wtw-metadata.csv")
#'   utils::write.csv(metadata, path, row.names = FALSE)
#' }
#'
#' # Layers other than species need no spreadsheet; a product_id picks the
#' # catalogue row directly
#' wtw_layer_metadata(
#'   data.frame(
#'     file = "W_cover.tif", subdir = "themes/habitat", n_values = 1,
#'     max = 3, product_id = 3
#'   ),
#'   catalogue,
#'   species = list()
#' )
wtw_layer_metadata <- function(layers, catalogue, species,
                               legends = wtw_metadata_legends(),
                               goals = c(habitat = "0.2")) {
  call <- environment()
  layers <- check_metadata_layers(layers, call)
  check_metadata_catalogue(catalogue, "product_id" %in% names(layers), call)
  check_metadata_species(species, call)
  check_metadata_legends(legends, call)
  check_metadata_goals(goals, call)

  rows <- vapply(
    seq_len(nrow(layers)),
    function(i) metadata_catalogue_row(layers, i, catalogue, call),
    integer(1)
  )
  cat_rows <- catalogue[rows, , drop = FALSE]
  is_species <- cat_rows$category %in% "species"
  n <- layers$n_values

  name <- metadata_text(cat_rows$legend_name)
  goal <- unname(goals[match(cat_rows$category, names(goals))])
  goal[is.na(goal) & !cat_rows$category %in% names(goals)] <- ""
  goal <- as.character(goal)
  if (any(is_species)) {
    sp <- metadata_species_rows(layers, cat_rows, is_species, species, call)
    name[is_species] <- sp$name
    goal[is_species] <- sp$goal
  }

  legend_color <- metadata_text(cat_rows$legend_color)
  legend_label <- metadata_text(cat_rows$legend_label)
  style <- match(cat_rows$short_name, legends$short_name)
  pick <- function(own, column_1, column_2) {
    out <- own
    for (k in 1:2) {
      column <- if (k == 1) column_1 else column_2
      set <- n == k & !is.na(style)
      value <- as.character(legends[[column]])[style[set]]
      out[set] <- ifelse(is.na(value), own[set], value)
    }
    out
  }

  values <- rep("", length(n))
  two <- n == 2
  values[two] <- paste0("0,", layers$max[two])
  values[two & layers$max %in% 1] <- "0, 1"
  values[n == 1] <- as.character(layers$max[n == 1])

  data.frame(
    Type = metadata_text(cat_rows$type),
    Theme = metadata_text(cat_rows$theme_group_name),
    File = layers$file,
    Name = name,
    Legend = c("manual", "continuous")[(n > 2) + 1],
    Values = values,
    Color = pick(legend_color, "color_1", "color_2"),
    Labels = pick(legend_label, "label_1", "label_2"),
    Unit = metadata_text(cat_rows$unit),
    Provenance = metadata_text(cat_rows$provenance),
    Visible = metadata_text(cat_rows$visible),
    Hidden = metadata_text(cat_rows$hidden),
    Downloadable = metadata_text(cat_rows$downloadable),
    Goal = goal,
    stringsAsFactors = FALSE
  )
}

#' Colours and labels of Where To Work layers with one or two values
#'
#' The colours and labels wtw-data-prep2's step 04 gives layers with one or
#' two distinct values over the planning units, by NAT_DATA catalogue
#' `short_name`, in place of the catalogue's own. It is the default
#' `legends` of [wtw_layer_metadata()]; change rows or add some for other
#' conventions.
#'
#' @section Method:
#' Nothing is computed: the table is step 04's `case_when()` conditions on
#' `short_name` and the number of distinct values, written as data. A layer
#' with one distinct value (it covers every planning unit with the same
#' value) gets `color_1` and `label_1`; one with two (such as 0 and 1)
#' `color_2` and `label_2`. `NA` keeps the catalogue's `legend_color` or
#' `legend_label`, as do layers with more than two values and short names
#' not in the table. The table has `IUCN_BIRD`, as step 04 does, but
#' NAT_DATA's bird rows are `IUCN_BIRD_S1` to `IUCN_BIRD_S3`, so birds get
#' the catalogue's colours and labels; that is step 04's result, kept.
#'
#' @return A data frame with one row per short name and the character
#'   columns `short_name`, `color_1`, `label_1`, `color_2` and `label_2`
#'   (`NA` for the catalogue's own).
#'
#' @family wtw
#' @seealso [wtw_layer_metadata()], which uses it.
#' @export
#'
#' @examples
#' wtw_metadata_legends()
#'
#' # Another colour for single-value KBA layers
#' legends <- wtw_metadata_legends()
#' legends$color_1[legends$short_name == "KBA"] <- "#000000"
wtw_metadata_legends <- function() {
  data.frame(
    short_name = c(
      "ECCC_CH", "ECCC_SAR", "IUCN_AMPH", "IUCN_BIRD", "IUCN_MAMM",
      "IUCN_REPT", "NSC_END", "NSC_SAR", "NSC_SPP", "NCC_SDM",
      "NCC_SAR_AOH", "KBA", "CPCAD"
    ),
    color_1 = c(
      "#756bb1", "#fb9a99", "#a6cee3", "#ff7f00", "#b15928", "#b2df8a",
      "#4575b4", "#d73027", "#e6f598", "#ecde10", "#da10ec", "#1c9099",
      "#7fbc41"
    ),
    label_1 = c(
      "Habitat", "Range", "Habitat", "Habitat", "Habitat", "Habitat",
      "Occurrence", "Occurrence", "Occurrence", "Habitat", "Habitat", "KBA",
      "included"
    ),
    color_2 = c(
      "#00000000, #756bb1", "#00000000, #fb9a99", NA, NA, NA, NA, NA, NA,
      NA, NA, "#00000000, #da10ec", NA, NA
    ),
    label_2 = NA_character_,
    stringsAsFactors = FALSE
  )
}

#' Catalogue values as text, as step 04's `c()` makes them
#'
#' @param x A catalogue column (subset to the layers' rows).
#' @return `as.character(x)`: numbers with up to 15 significant digits,
#'   logicals as `"TRUE"` and `"FALSE"`, `NA` kept.
#' @noRd
metadata_text <- function(x) {
  as.character(x)
}

#' The catalogue row of one layer
#'
#' @param layers The checked layers.
#' @param i The layer's row number.
#' @param catalogue The checked catalogue.
#' @param call The environment that errors name.
#' @return The row number in `catalogue`; an error naming the layer if
#'   there is none or more than one.
#' @noRd
metadata_catalogue_row <- function(layers, i, catalogue, call) {
  file <- layers$file[i]
  subdir <- layers$subdir[i]
  path <- as.character(catalogue$path)
  path[is.na(path)] <- ""
  how <- NULL
  if ("product_id" %in% names(layers) && !is.na(layers$product_id[i])) {
    id <- layers$product_id[i]
    rows <- which(catalogue$product_id == id)
    how <- "with {.field product_id} {id}"
  } else {
    rows <- which(catalogue$category %in% "species" & path == subdir)
    if (length(rows) > 1) {
      season <- regmatches(
        file, regexpr("(?<=_)[0-9]+(?=_)", file, perl = TRUE)
      )
      if (length(season) == 0) {
        cli::cli_abort(
          c(
            "Layer {.file {file}} in {.file {subdir}} must match one row of
            {.arg catalogue}.",
            "x" = "{length(rows)} rows share species folder {.file {subdir}},
            and the file name has no season (a number between underscores)
            to choose one."
          ),
          call = call
        )
      }
      short_name <- paste0(toupper(basename(subdir)), "_S", season)
      how <- paste(
        "for species folder {.file {subdir}} with {.field short_name}",
        "{.str {short_name}}"
      )
      rows <- rows[catalogue$short_name[rows] %in% short_name]
    } else if (length(rows) == 0) {
      rows <- which(catalogue$wtw_file_name %in% file)
      how <- "with {.field wtw_file_name} {.str {file}}"
    }
  }
  if (length(rows) != 1) {
    cli::cli_abort(
      c(
        "Layer {.file {file}} in {.file {subdir}} must match one row of
        {.arg catalogue}.",
        "x" = paste(
          if (length(rows) == 0) "No row" else "{length(rows)} rows", how,
          if (length(rows) == 0) "was found." else "were found."
        )
      ),
      call = call
    )
  }
  rows
}

#' Species names and goals from the species spreadsheet
#'
#' @param layers The checked layers.
#' @param cat_rows The layers' catalogue rows.
#' @param is_species Which layers are species.
#' @param species The species spreadsheet's sheets.
#' @param call The environment that errors name.
#' @return A list of `name` and `goal`, character vectors for the species
#'   layers; an error naming a layer with no sheet, or with no row or
#'   several in it.
#' @noRd
metadata_species_rows <- function(layers, cat_rows, is_species, species,
                                  call) {
  file <- layers$file[is_species]
  sheet <- toupper(basename(as.character(cat_rows$path[is_species])))
  name <- goal <- character(length(file))
  for (s in unique(sheet)) {
    here <- which(sheet == s)
    if (!s %in% names(species)) {
      cli::cli_abort(
        c(
          "Species layer {.file {file[here[1]]}} in
          {.file {layers$subdir[is_species][here[1]]}}
          needs the sheet {.str {s}} in {.arg species}.",
          "i" = if (length(species) == 0) {
            "{.arg species} has no sheets."
          } else {
            "Sheets: {.str {names(species)}}."
          }
        ),
        call = call
      )
    }
    x <- species[[s]]
    missing <- setdiff(c("File", "Common_Name", "Goal"), names(x))
    if (length(missing) > 0) {
      cli::cli_abort(
        "Sheet {.str {s}} of {.arg species} must have {.field File},
        {.field Common_Name} and {.field Goal} columns; {.field {missing}}
        {?is/are} missing.",
        call = call
      )
    }
    sheet_files <- as.character(x$File)
    keys <- unique(sheet_files)
    n_rows <- tabulate(match(sheet_files, keys), nbins = length(keys))
    found <- n_rows[match(file[here], keys)]
    found[is.na(found)] <- 0L
    bad <- which(found != 1)
    if (length(bad) > 0) {
      cli::cli_abort(
        c(
          "Species layer {.file {file[here[bad[1]]]}} in
          {.file {layers$subdir[is_species][here[bad[1]]]}} must match
          one row of sheet {.str {s}} of {.arg species}.",
          "x" = "{found[bad[1]]} rows with {.field File}
          {.str {file[here[bad[1]]]}}
          were found."
        ),
        call = call
      )
    }
    idx <- match(file[here], sheet_files)
    name[here] <- as.character(x$Common_Name[idx])
    goal[here] <- as.character(x$Goal[idx])
  }
  list(name = name, goal = goal)
}

#' Check the `layers` argument of `wtw_layer_metadata()`
#'
#' @param layers The value given.
#' @param call The environment that errors name.
#' @return `layers` with `file` and `subdir` as character (`NA` subdir as
#'   `""`) and `n_values` and `max` as double; an error naming the first
#'   problem.
#' @noRd
check_metadata_layers <- function(layers, call) {
  if (!is.data.frame(layers)) {
    cli::cli_abort(
      "{.arg layers} must be a data frame, not
      {.obj_type_friendly {layers}}.",
      call = call
    )
  }
  needed <- c("file", "subdir", "n_values", "max")
  missing <- setdiff(needed, names(layers))
  if (length(missing) > 0) {
    cli::cli_abort(
      c(
        "{.arg layers} must have {.field {needed}} columns.",
        "x" = "Missing: {.field {missing}}."
      ),
      call = call
    )
  }
  file <- layers$file
  if (!is.character(file) || anyNA(file) || !all(nzchar(file))) {
    cli::cli_abort(
      "{.field file} in {.arg layers} must hold non-empty file names, with
      no {.code NA}.",
      call = call
    )
  }
  if (!is.character(layers$subdir) && !all(is.na(layers$subdir))) {
    cli::cli_abort(
      "{.field subdir} in {.arg layers} must hold folder paths (strings).",
      call = call
    )
  }
  n <- layers$n_values
  ok <- is.numeric(n) && !anyNA(n) && all(n >= 0) &&
    all(n == round(n))
  if (!ok) {
    cli::cli_abort(
      "{.field n_values} in {.arg layers} must hold whole numbers of 0 or
      more, with no {.code NA}.",
      call = call
    )
  }
  if (!is.numeric(layers$max) && !all(is.na(layers$max))) {
    cli::cli_abort(
      "{.field max} in {.arg layers} must hold numbers.",
      call = call
    )
  }
  layers <- as.data.frame(layers)
  subdir <- as.character(layers$subdir)
  subdir[is.na(subdir)] <- ""
  layers$subdir <- subdir
  layers$n_values <- as.double(n)
  layers$max <- as.double(layers$max)
  layers
}

#' Check the `catalogue` argument of `wtw_layer_metadata()`
#'
#' @param catalogue The value given.
#' @param product_id Whether `layers` has a `product_id` column.
#' @param call The environment that errors name.
#' @return `catalogue`, invisibly; an error if it is not a data frame or
#'   lacks a column needed.
#' @noRd
check_metadata_catalogue <- function(catalogue, product_id, call) {
  if (!is.data.frame(catalogue)) {
    cli::cli_abort(
      "{.arg catalogue} must be a data frame, not
      {.obj_type_friendly {catalogue}}.",
      call = call
    )
  }
  needed <- c(
    "type", "category", "legend_name", "theme_group_name", "short_name",
    "path", "wtw_file_name", "legend_color", "legend_label", "unit",
    "provenance", "visible", "hidden", "downloadable",
    if (product_id) "product_id"
  )
  missing <- setdiff(needed, names(catalogue))
  if (length(missing) > 0) {
    cli::cli_abort(
      c(
        "{.arg catalogue} must have the NAT_DATA catalogue's columns.",
        "x" = "Missing: {.field {missing}}.",
        "i" = "Read it with
        {.code read_natdata_metadata(natdata_dir, active_only = FALSE)}."
      ),
      call = call
    )
  }
  invisible(catalogue)
}

#' Check the `species` argument of `wtw_layer_metadata()`
#'
#' @param species The value given.
#' @param call The environment that errors name.
#' @return `species`, invisibly; an error if it is not a list of data
#'   frames, named where it has any.
#' @noRd
check_metadata_species <- function(species, call) {
  named <- length(species) == 0 ||
    (!is.null(names(species)) && !anyNA(names(species)))
  ok <- is.list(species) && !is.data.frame(species) &&
    all(vapply(species, is.data.frame, logical(1))) && named
  if (!ok) {
    cli::cli_abort(
      c(
        "{.arg species} must be a named list of data frames, one per sheet.",
        "i" = "Read it with {.fn read_natdata_species_metadata}."
      ),
      call = call
    )
  }
  invisible(species)
}

#' Check the `legends` argument of `wtw_layer_metadata()`
#'
#' @param legends The value given.
#' @param call The environment that errors name.
#' @return `legends`, invisibly; an error if it is not a data frame with the
#'   columns needed and unique short names.
#' @noRd
check_metadata_legends <- function(legends, call) {
  needed <- c("short_name", "color_1", "label_1", "color_2", "label_2")
  ok <- is.data.frame(legends) && all(needed %in% names(legends))
  if (!ok) {
    cli::cli_abort(
      c(
        "{.arg legends} must be a data frame with {.field {needed}}
        columns.",
        "i" = "See {.fn wtw_metadata_legends}."
      ),
      call = call
    )
  }
  repeated <- unique(legends$short_name[duplicated(legends$short_name)])
  if (length(repeated) > 0) {
    cli::cli_abort(
      "{.field short_name} in {.arg legends} must be unique;
      {.str {repeated}} {?is/are} repeated.",
      call = call
    )
  }
  invisible(legends)
}

#' Check the `goals` argument of `wtw_layer_metadata()`
#'
#' @param goals The value given.
#' @param call The environment that errors name.
#' @return `goals`, invisibly; an error if it is not a named character
#'   vector with unique names.
#' @noRd
check_metadata_goals <- function(goals, call) {
  goal_names <- names(goals)
  named <- !is.null(goal_names) && !anyNA(goal_names) &&
    all(nzchar(goal_names)) && !anyDuplicated(goal_names)
  named <- named || length(goals) == 0
  ok <- is.character(goals) && named
  if (!ok) {
    cli::cli_abort(
      "{.arg goals} must be a character vector named by catalogue
      {.field category}, with unique names, such as
      {.code c(habitat = \"0.2\")}.",
      call = call
    )
  }
  invisible(goals)
}
