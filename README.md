
# OceanDataTools (ODT)

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.19115529.svg)](https://doi.org/10.5281/zenodo.19115529)

**OceanDataTools (ODT)** is a MATLAB toolbox designed for the processing, organization, analysis, and visualization of oceanographic and geophysical datasets.

ODT provides an integrated and modular environment that combines standalone scientific functions with an object-oriented framework for working with multidimensional environmental data. Its main objective is to simplify common oceanographic workflows while maintaining flexibility, consistency, and compatibility with standard MATLAB operations.

![ODT example](Images/seaLevel_example.jpg)

## Overview

ODT brings together tools commonly required in physical and biogeochemical oceanography, marine data analysis, and geospatial processing. Its capabilities include:

- Reading, inspecting, and organizing oceanographic datasets.
- Geographic calculations and spatial data manipulation.
- Oceanographic and geophysical diagnostics.
- Statistical analysis, climatology, and temporal transformations.
- Spatial extraction, interpolation, and grid operations.
- Scientific visualization and graphical representation.
- NetCDF and tabular data input and output.

The toolbox supports both traditional MATLAB workflows based on standalone functions and an integrated object-oriented approach centered on the `oceanData` class.

## The oceanData framework

A central feature of ODT 3.0 is the introduction of `oceanData`, a data object designed to organize oceanographic variables, coordinates, and metadata within a common structure.

Instead of handling data arrays and their corresponding coordinate vectors independently, `oceanData` keeps them together, providing a consistent interface for performing common operations.

The object organizes its functionality through specialized method groups:

| Method group | Main capabilities |
|---|---|
| `graphics` | Maps, plots, vector fields, mosaics, and scientific visualization. |
| `geo` | Geographic operations, regions of interest, and polygon handling. |
| `grid` | Spatial extraction, cropping, and grid-based analysis. |
| `transform` | Climatologies, anomalies, temporal and spatial resampling, and data transformations. |
| `stats` | Basic statistics and grouped statistical analysis. |
| `series` | Vertical interpolation and profile-related operations. |

These methods provide an organized interface to the toolbox functionality while preserving the use of independent functions when more direct control is required.

**ODT design philosophy:**

Standalone functions implement the scientific algorithms. `oceanData` methods organize inputs and outputs and return `oceanData` objects or the natural output type, such as tables, figures, or numerical results.

This approach allows users to work with complete oceanographic datasets while retaining the flexibility of MATLAB.

## Main capabilities

### Data input and output

ODT provides tools for inspecting, reading, and writing oceanographic datasets.

Supported workflows include:

- NetCDF dataset inspection and reading.
- Automatic identification of geographic and temporal coordinates.
- Spatial and depth subsetting.
- Reading tabular datasets.
- Writing NetCDF and tabular files.
- Coordinate-name standardization.
- Dataset metadata inspection.

Main functions include `infoOcean`, `readOceanData`, `infoOceanNc`, `readOceanNC`, `infoOceanTabular`, `readOceanTabular`, `writeNC`, and `writeTabular`.

### Geographic utilities

Functions for geographic calculations and spatial manipulation, including:

- Great-circle distances and geographic gradients.
- Grid and shapefile cropping.
- Geographic interpolation.
- Coordinate indexing and transformations.
- Geographic circles and polygon operations.
- Coastline extraction using GSHHG.

### Oceanographic analysis

Scientific diagnostics for physical and biogeochemical oceanography, including:

- Geostrophic velocity and relative vorticity.
- Okubo–Weiss parameter and Rossby deformation radius.
- Stratification and Brunt–Väisälä frequency.
- Mixed-layer depth estimation.
- Ocean front and marine heatwave detection.
- Wind stress curl and Ekman pumping.
- Water-mass analysis.
- Vertical profile analysis and integration.

### Statistical analysis

Tools for analyzing spatial and temporal environmental data:

- Basic and grouped statistics.
- Empirical orthogonal function (EOF) analysis.
- Climatology generation and updating.
- Harmonic period detection and signal reconstruction.
- Temporal resampling.
- Regime-shift analysis.
- Signal smoothing and filtering.
- Jenks natural breaks classification.
- Trend and seasonal decomposition.

### Spatial operations and interpolation

ODT includes tools for working with gridded and scattered datasets:

- Polygon-based spatial masking.
- Geographic region creation and manipulation.
- Point extraction from multidimensional datasets.
- Spatial cropping and selection.
- Regular-grid and scattered-data interpolation.
- Spatial and temporal data transformations.

### Scientific visualization

Visualization utilities for oceanographic and geophysical applications:

- Colored vector fields and vector series.
- Spatial maps and multidimensional mosaics.
- NaN-aware image visualization.
- Shaded anomaly and confidence-band plots.
- Seasonal background shading.
- Geographic land representation.
- Custom colorbars and colormaps.
- Animated GIF generation.

## Installation

Clone the repository and add the toolbox to the MATLAB path:

```bash
git clone https://github.com/edugonrod/OceanDataTools.git
```

Then, in MATLAB:

```matlab
addpath(genpath('OceanDataTools'))
savepath
```

**Requirements:** MATLAB R2024a or later.

Some functions may require additional MATLAB toolboxes or external datasets, depending on their specific functionality.

## Basic workflow

A typical workflow using the `oceanData` framework consists of inspecting a dataset, reading its variables, and performing operations through the corresponding method groups.

```matlab
% Inspect the dataset
cfg = infoOcean("thetao.nc");

% Select variables
cfg.index = 1;

% Read the dataset
od = readOceanData(cfg);

% Generate a spatial visualization
od.graphics.map("thetao");

% Calculate basic statistics
result = od.stats.basicStats("thetao");
```

ODT also supports traditional workflows using standalone functions, allowing users to work directly with MATLAB arrays and structures.

## Toolbox structure

```text
OceanDataTools/
├── @oceanData/
├── Methods/
├── Geo/
├── Graphics/
├── IO/
├── Masks/
├── Ocean/
├── Stats/
├── Utils/
├── Colormaps/
├── Images/
├── Contents.m
├── CITATION.cff
└── README.md
```

The `@oceanData` directory contains the main data class, while `Methods` contains its specialized method implementations. The remaining directories organize standalone functions according to their main purpose.

## Changes in version 3.0.0

Version 3.0 represents a major evolution of OceanDataTools, introducing an object-oriented framework and expanding its data management, analysis, and visualization capabilities.

### New features

- Introduction of the `oceanData` class and its specialized method groups.
- Unified workflows for inspecting, reading, and organizing oceanographic datasets.
- Support for tabular data input and output.
- New NetCDF writing capabilities.
- Expanded spatial and geographic operations.
- New statistical tools, including regime-shift analysis, signal filtering, and trend decomposition.
- New visualization utilities, including mosaics and vector-field representations.
- New interpolation utilities for regular grids and scattered data.
- Additional coordinate and indexing utilities.

### Updated functions

Several existing functions were modernized to improve API consistency, coordinate handling, data management, and compatibility with the new framework. NetCDF reading, geographic operations, statistical utilities, and visualization functions received updates.

### Removed functions

Some functions included in previous versions were removed as part of the toolbox reorganization.

In particular, the eddy detection and tracking functions (`detectEddies`, `maskEddies`, and `trackEddies`) were discontinued because equivalent capabilities are available through established oceanographic products, including those provided by the Copernicus Marine Service (CMEMS).

Other functions were removed or reorganized as part of the modernization of the toolbox.

## Dependencies

Some functions may require additional resources, including:

- MATLAB Mapping Toolbox for selected geographic operations.
- GSHHG shoreline database for coastline-related functions.

Most toolbox functions rely on standard MATLAB functionality.

## Author

**Eduardo Gonzalez Rodriguez**  
Centro de Investigación Científica y de Educación Superior de Ensenada (CICESE)  
Unidad Académica La Paz  
La Paz, Baja California Sur, Mexico.

## Citation

If you use OceanDataTools in scientific work, please cite the software using the following DOI:

https://doi.org/10.5281/zenodo.25017021

Citation metadata are also provided in `CITATION.cff`.
