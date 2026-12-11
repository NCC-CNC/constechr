# Package index

## Areas of interest

Read an AOI and rasterize it onto a template or a new grid.

- [`rasterize_aoi()`](https://ncc-cnc.github.io/constechr/reference/rasterize_aoi.md)
  : Rasterize an area of interest
- [`read_aoi()`](https://ncc-cnc.github.io/constechr/reference/read_aoi.md)
  : Read an area of interest

## Vector layers

Read one layer of a vector file as stored.

- [`read_layer()`](https://ncc-cnc.github.io/constechr/reference/read_layer.md)
  : Read one layer of a vector file

## Rasters

Align, polygonize and write rasters, convert values to a raster data
type, and build the boundary matrix of a lat/long raster.

- [`align_raster()`](https://ncc-cnc.github.io/constechr/reference/align_raster.md)
  : Align a raster to a template
- [`convert_to_datatype()`](https://ncc-cnc.github.io/constechr/reference/convert_to_datatype.md)
  : Convert values to a raster data type
- [`geodesic_boundary_matrix()`](https://ncc-cnc.github.io/constechr/reference/geodesic_boundary_matrix.md)
  : Boundary matrix of a lat/long raster, in geodesic metres
- [`polygonize_raster()`](https://ncc-cnc.github.io/constechr/reference/polygonize_raster.md)
  : Polygonize a raster, by cell or by value
- [`write_raster_file()`](https://ncc-cnc.github.io/constechr/reference/write_raster_file.md)
  : Write a raster to one file
- [`write_rasters()`](https://ncc-cnc.github.io/constechr/reference/write_rasters.md)
  : Write rasters to files

## rij matrices and extraction

Read layers as rij matrices, clip them to an AOI, rebuild rasters,
extract many layers at once and compute per-layer statistics.

- [`clip_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/clip_rij_matrix.md)
  : Clip an rij matrix to an area of interest
- [`extract_layers()`](https://ncc-cnc.github.io/constechr/reference/extract_layers.md)
  : Extract many layers for an area of interest
- [`read_rij_matrix()`](https://ncc-cnc.github.io/constechr/reference/read_rij_matrix.md)
  : Read a layer as an rij matrix
- [`rij_layer_stats()`](https://ncc-cnc.github.io/constechr/reference/rij_layer_stats.md)
  : Per-layer statistics of an rij matrix
- [`rij_matrix_to_raster()`](https://ncc-cnc.github.io/constechr/reference/rij_matrix_to_raster.md)
  : Rebuild rasters from an rij matrix

## NAT_DATA

The national template, layer catalogue, species spreadsheet and 1 km
planning units.

- [`create_1km_grid()`](https://ncc-cnc.github.io/constechr/reference/create_1km_grid.md)
  : NAT_DATA 1 km planning units for an area of interest
- [`natdata_template()`](https://ncc-cnc.github.io/constechr/reference/natdata_template.md)
  : The national template raster in a NAT_DATA folder
- [`read_natdata_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_metadata.md)
  : Read the NAT_DATA layer catalogue
- [`read_natdata_species_metadata()`](https://ncc-cnc.github.io/constechr/reference/read_natdata_species_metadata.md)
  : Read the NAT_DATA species spreadsheet

## Where To Work projects

Project folders, planning units, NAT_DATA extraction, templates and
layer metadata.

- [`create_dataprep_template()`](https://ncc-cnc.github.io/constechr/reference/create_dataprep_template.md)
  : Write the dataprep.csv template of a Where To Work project
- [`create_wtw_planning_units()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_planning_units.md)
  : Where To Work planning units for an area of interest
- [`create_wtw_project_folder()`](https://ncc-cnc.github.io/constechr/reference/create_wtw_project_folder.md)
  : Create the folders of a Where To Work project
- [`dataprep_columns()`](https://ncc-cnc.github.io/constechr/reference/dataprep_columns.md)
  : Columns of the Where To Work dataprep.csv template
- [`extract_wtw_natdata()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata.md)
  : Extract NAT_DATA layers into a Where To Work project
- [`extract_wtw_natdata_sparse()`](https://ncc-cnc.github.io/constechr/reference/extract_wtw_natdata_sparse.md)
  : Extract NAT_DATA layers into sparse Where To Work inputs
- [`load_wtw_sparse_matrices()`](https://ncc-cnc.github.io/constechr/reference/load_wtw_sparse_matrices.md)
  : Load the matrices of a sparse Where To Work project
- [`read_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/read_wtw_sparse_project.md)
  : Read and check the layer table of a sparse Where To Work project
- [`write_wtw_sparse_project()`](https://ncc-cnc.github.io/constechr/reference/write_wtw_sparse_project.md)
  : Write a sparse Where To Work project from sparse layers and metadata
- [`wtw_layer_metadata()`](https://ncc-cnc.github.io/constechr/reference/wtw_layer_metadata.md)
  : Where To Work layer metadata from layer statistics
- [`wtw_metadata_legends()`](https://ncc-cnc.github.io/constechr/reference/wtw_metadata_legends.md)
  : Colours and labels of Where To Work layers with one or two values
- [`wtw_project_folders()`](https://ncc-cnc.github.io/constechr/reference/wtw_project_folders.md)
  : Folders of a Where To Work project
