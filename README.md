# OceanDataTools (ODT)

Version 2.1

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.19115529.svg)](https://doi.org/10.5281/zenodo.19115529)

**OceanDataTools (ODT)** is a MATLAB toolbox for processing, analyzing, and visualizing oceanographic and geophysical datasets.

![ODT example](Images/seaLevel_example.jpg)

The toolbox provides lightweight and modular utilities commonly required in physical and biogeochemical oceanography, including:

- geographic computations
- eddy detection and tracking
- ocean front detection
- mixed-layer and pycnocline diagnostics
- climatology generation
- time-series analysis
- polygon masking and spatial selection
- scientific visualization tools
- NetCDF ocean-data reading and inspection utilities

ODT is designed to provide reusable scientific utilities with minimal dependencies while remaining compatible with standard MATLAB workflows.

---

## What's New in v2.1

Version 2.1 focuses on API consistency, toolbox modernization, and improved usability.

Major changes include:

- Standardized coordinate ordering using the `lat, lon` convention across the toolbox.
- Adoption of cell-array coordinate syntax in many spatial functions:
  
      {latvec, lonvec}
      {latpoly, lonpoly}

- Improved consistency between interpolation, extraction, masking, and polygon utilities.
- Updated documentation and examples.
- Numerous bug fixes and internal improvements.

These changes simplify function usage, improve readability, and provide a more consistent user experience throughout OceanDataTools.
# Installation

Clone the repository and add it to your MATLAB path:

```matlab
git clone https://github.com/edugonrod/OceanDataTools.git

addpath(genpath('OceanDataTools'))
savepath
```

---

# Toolbox Structure

```text
OceanDataTools/
├── Geo/
├── Graphics/
├── Masks/
├── Ocean/
├── IO/
├── Stats/
├── Utils/
└── Colormaps/
```

Each directory groups functions by purpose.

---

# Main Capabilities

## Geographic Utilities

Functions for geographic calculations and spatial grid manipulation:

- great-circle distance calculations
- geographic gradients on spherical grids
- shapefile and grid cropping
- geographic kriging interpolation
- coordinate indexing utilities
- astronomical season-date estimation
- coastline extraction from GSHHG database
- kilometer-to-degree conversions

### Main functions

```text
geoDistance
geoGradient
cropGrid
cropShapefile
krigingGeo
llToIndex
geoCircle
gshhgLand
kmToDeg
seasonDates
```

---

## Oceanographic Analysis

Diagnostics commonly used in physical and biogeochemical oceanography:

- geostrophic velocity
- relative vorticity
- Okubo–Weiss parameter
- Rossby deformation radius
- Brunt–Vaisälä frequency
- water-column stratification diagnostics
- mixed-layer and pycnocline depth estimation
- vertical structure diagnostics
- marine heatwave detection
- ocean front detection
- eddy detection, masking, tracking, and statistics
- wind stress curl and Ekman pumping
- vector-direction diagnostics
- vertical profile fitting and integration

### Main functions

```text
geostrophicVelocity
relativeVorticity
okuboWeiss
rossbyRadius
stratification
bruntVaisala
mixedLayerDepth
profileStructure
fitProfileIntegral
detectEddies
maskEddies
trackEddies
eddyStats
detectFronts
windStressCurl
uvExtreme
uvToAngle
uvToDir
uvToWindDir
dirToUV
windDirToDeg
waterMasses
windrose
tsDiagram
```

---

## Time Series and Statistics

Tools for statistical analysis and climatology generation:

- incremental statistics
- harmonic period detection
- EOF analysis
- climatology construction and updates
- group-based statistical summaries
- Jenks natural breaks classification
- temporal aggregation and resampling

### Main functions

```text
cumStats
eofAnalysis
findPeriods
initClimatology
updateClimatology
getClimatology
initStats
jenksbreaks
groupStats
resampleTime
reconstructPeriods
```

---

## Masking and Spatial Selection

Polygon tools for efficient masking and regional analysis:

- raster masks from polygons
- polygon optimization for fast plotting
- multi-polygon point inclusion tests
- interactive polygon drawing

### Main functions

```text
polygonsToMask
optimizePolygons
inpolygons
drawGeoPolygons
```

---

## Visualization Tools

Utilities for scientific visualization:

- colored vector-field plotting
- shaded confidence bands
- anomaly highlighting
- seasonal background shading
- NaN-aware image visualization
- animated GIF generation
- logarithmic colorbars
- colorbar labeling
- axis styling utilities

### Main functions

```text
quiverColor
plotBand
shadeAnomaly
plotSeasons
fancyFrame
colorbarLabel
imagescNaN
gifWriter
logbar
minorticks
splitXtickLabels
drawPoints
windrose
tsDiagram
```

---

## Data Input/Output

Tools for reading and inspecting oceanographic datasets:

- NetCDF ocean-data readers
- metadata inspection utilities
- NASA Blue Marble imagery reader
- recursive file-search utilities

### Main functions

```text
readOceanNC
infoOceanNc
readBluemarble
findFiles
```

---

## Utility Functions

General-purpose utilities supporting scientific workflows:

- area-weighted statistics
- date conversion utilities
- indexing helpers
- duplicate detection
- coordinate rotation
- percentage normalization
- struct unpacking tools

### Main functions

```text
areaIntegral
areaMean
areaWeights
consecutive
dateToYMD
duplicates
entire
extractValues
fraction
index2Dto3D
indexDates
indexGroups
isentire
iseven
isodd
minmax
rotateCoords
sub2ind3d
toPercent
transectToIndex
unpackstruct
ymdToDatetime
```

---

## Colormaps

Oceanographic colormaps and color utilities:

```text
algae
distinctColors
parcmap
sstcmap
stdcmap
wyrcmap
```

---

# Example

```matlab
cfg = infoOceanNc('file.nc');
out = readOceanNC(cfg);

[u,v] = geostrophicVelocity(out.adt,out.lonvec,out.latvec);

quiverColor(out.lonvec,out.latvec,u,v)

colorbarLabel('Velocity [m s^{-1}]')

fancyFrame
```

---

# Dependencies

Some functions may require:

- MATLAB Mapping Toolbox
- GSHHG shoreline database
- TEOS-10 toolbox (optional for selected oceanographic diagnostics)

Most utilities work with standard MATLAB installations.

---

# Author

Eduardo Gonzalez Rodriguez  
CICESE – Centro de Investigación Científica y de Educación Superior de Ensenada  
La Paz, Baja California Sur, Mexico  

---

# Citation

If you use this toolbox in scientific work, please cite it using the information provided in the `CITATION.cff` file or through the Zenodo DOI:

https://doi.org/10.5281/zenodo.19115529
