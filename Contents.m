
% OceanDataTools (ODT)
% MATLAB toolbox for oceanographic and geophysical data analysis
%
% Author:
%   Eduardo Gonzalez Rodriguez
%   CICESE, Unidad Academica La Paz
%
% Version:
%   3.0.0
%
% Highlights:
%   - Introduction of the oceanData object-oriented framework
%   - Unified organization of oceanographic variables and coordinates
%   - Specialized methods for graphics, geography, grids, statistics,
%     transformations, and vertical series
%   - Expanded NetCDF and tabular data input/output capabilities
%   - New spatial interpolation and data manipulation utilities
%   - Modernized functions and improved API consistency
%
% -------------------------------------------------------------------------
% OCEANDATA FRAMEWORK
%
%   oceanData           - Oceanographic data object
%
%   Object properties:
%       coords          - Coordinate names
%       varnames        - Data variable names
%       cfg             - Dataset configuration and metadata
%
%   Method groups:
%       od.graphics     - Scientific visualization
%       od.geo          - Geographic operations and regions of interest
%       od.grid         - Spatial extraction, cropping, and grid analysis
%       od.transform    - Climatology, anomalies, and data transformations
%       od.stats        - Statistical analysis
%       od.series       - Vertical interpolation and profile operations
%
%   Main methods:
%       od.graphics.plot
%       od.graphics.map
%       od.graphics.quiver
%       od.graphics.gridMosaic
%       od.geo.roi
%       od.geo.oceanPolygon
%       od.geo.inPolygons
%       od.grid.extractValues
%       od.grid.crop
%       od.grid.eof
%       od.transform.climatology
%       od.transform.anomaly
%       od.transform.resampleTime
%       od.transform.resampleSpace
%       od.transform.resampleDepth
%       od.stats.basicStats
%       od.stats.groupStats
%       od.series.interpolate
%
% -------------------------------------------------------------------------
% GEO (Geographic utilities)
%
%   cropGrid            - Crop gridded datasets using coordinate limits
%   cropShapefile       - Crop shapefile structures
%   geoCircle           - Generate geographic circle coordinates
%   geoDistance         - Great-circle and cumulative distance
%   geoGradient         - Gradient on geographic grids
%   gshhgLand           - Extract land polygons from GSHHG database
%   kmToDeg             - Convert kilometers to degrees
%   krigingGeo          - Geographic kriging interpolation
%   llToIndex           - Convert latitude/longitude to grid indices
%   seasonDates         - Compute astronomical season dates
%
% -------------------------------------------------------------------------
% GRAPHICS (Visualization utilities)
%
%   colorbarLabel       - Add labels to colorbars
%   colorbarpro         - Enhanced colorbar formatting
%   drawLand            - Draw land polygons from GSHHG
%   drawPoints          - Draw styled point markers
%   fancyFrame          - Format axes frames
%   gifWriter           - Create animated GIFs
%   imagescMosaic       - Display spatial data mosaics
%   imagescNaN          - Display images preserving NaN transparency
%   logbar              - Logarithmic colorbar
%   minorticks          - Enable minor ticks on axes
%   plotBand            - Plot shaded confidence bands
%   plotSeasons         - Plot seasonal background shading
%   quiverColor         - Colored vector-field plots
%   quiverColorBins     - Vector fields with discrete magnitude colors
%   quiverSeries        - Plot vector components as series
%   shadeAnomaly        - Highlight anomalies
%   splitXtickLabels    - Split x-axis tick labels into multiple rows
%
% -------------------------------------------------------------------------
% MASKS (Polygon and geographic masking)
%
%   createGeoPolygons   - Interactively create geographic polygons
%   createOceanPolygon  - Create ocean polygons from geographic regions
%   inpolygons          - Test point inclusion in polygons
%   optimizePolygons    - Optimize polygon structures
%   polygonsToMask      - Convert polygons to raster masks
%
% -------------------------------------------------------------------------
% OCEAN (Oceanographic analysis)
%
%   bruntVaisala        - Brunt-Vaisala frequency
%   detectFronts        - Ocean front detection
%   detectMHW           - Marine heatwave detection
%   dirToUV             - Convert direction and magnitude to vectors
%   eddyStats           - Eddy statistics
%   geostrophicVelocity - Geostrophic velocity from SSH
%   mixedLayerDepth     - Mixed-layer depth estimation
%   okuboWeiss          - Okubo-Weiss parameter
%   profileStructure    - Vertical profile diagnostics
%   relativeVorticity   - Relative vorticity
%   rossbyRadius        - Rossby deformation radius
%   stratification      - Water-column stratification
%   tsDiagram           - Temperature-salinity diagram
%   uvExtreme           - Extract vectors at extreme speeds
%   uvToAngle           - Vector direction and magnitude
%   uvToDir             - Convert velocity components to direction
%   uvToWindDir         - Convert velocity components to wind direction
%   waterMasses         - Water-mass classification and analysis
%   windDirToDeg        - Convert wind direction strings to degrees
%   windStressCurl      - Wind stress curl and Ekman pumping
%   windrose            - Wind rose diagram
%
% -------------------------------------------------------------------------
% IO (Data input/output utilities)
%
%   convertToTabular    - Convert data to tabular representation
%   findFiles           - Recursive file search utility
%   infoOcean           - Inspect oceanographic datasets
%   infoOceanNc         - Inspect NetCDF metadata
%   infoOceanTabular    - Inspect tabular datasets
%   readBasemap         - Read basemap data
%   readBluemarble      - Read NASA Blue Marble imagery
%   readOceanData       - Read datasets into oceanData objects
%   readOceanNC         - Read oceanographic NetCDF datasets
%   readOceanTabular    - Read tabular oceanographic datasets
%   standardizeCoordinateName - Standardize coordinate names
%   writeNC             - Write NetCDF datasets
%   writeTabular        - Write tabular datasets
%
% -------------------------------------------------------------------------
% STATS (Statistical analysis)
%
%   basicStats          - Basic statistical analysis
%   cumStats            - Incremental statistics accumulator
%   eofAnalysis         - Empirical orthogonal function analysis
%   findPeriods         - Harmonic period detection
%   fitProfileIntegral  - Vertical profile fitting and integration
%   getClimatology      - Compute climatological fields
%   groupStats          - Group-based statistical summaries
%   initClimatology     - Initialize climatology datasets
%   initStats           - Initialize incremental statistics
%   jenksbreaks         - Jenks natural breaks classification
%   reconstructPeriods  - Reconstruct signals from harmonic periods
%   regimeShift         - Regime-shift analysis
%   resampleTime        - Temporal aggregation and resampling
%   smoothfilter        - Signal smoothing and filtering
%   tenddecomp          - Trend and seasonal decomposition
%   updateClimatology   - Update climatology datasets
%
% -------------------------------------------------------------------------
% UTILS (General utilities)
%
%   areaIntegral        - Area integral of gridded data
%   areaMean            - Area-weighted mean
%   areaWeights         - Area weights for latitude grids
%   consecutive         - Identify consecutive sequences
%   dateToYMD           - Convert datetime to year/month/day
%   duplicates          - Identify duplicate elements
%   entire              - Extract integer component
%   extractValues       - Extract values from arrays
%   fraction            - Extract fractional component
%   getReferenceVector  - Generate reference vectors
%   gridInterp          - Interpolate regular gridded data
%   hovmollerData       - Prepare Hovmoller data
%   index2Dto4D         - Convert 2D indices to 4D indices
%   indexDates          - Find indices corresponding to dates
%   indexGroups         - Find start/end indices of groups
%   isentire            - Test if values are integers
%   iseven              - Test even numbers
%   isodd               - Test odd numbers
%   minmax              - Minimum and maximum values with indices
%   rotateCoords        - Rotate coordinate systems
%   scatterInterp       - Interpolate scattered data
%   sub2ind4D           - Linear indexing for 4D arrays
%   toPercent           - Normalize data to percentages
%   transectToIndex     - Convert transects to grid indices
%   unwrapVars          - Unpack oceanData variables into MATLAB workspace
%   ymdToDatetime       - Convert year/month/day to datetime
%
% -------------------------------------------------------------------------
% COLORMAPS
%
%   algae               - Algae colormap
%   distinctColors      - Generate visually distinct colors
%   parcmap             - PAR colormap
%   sstcmap             - Sea surface temperature colormap
%   stdcmap             - Standard deviation colormap
%   wyrcmap             - White-yellow-red colormap
%
% -------------------------------------------------------------------------
% GitHub repository:
%   https://github.com/edugonrod/OceanDataTools
%
% DOI:
%   https://doi.org/10.5281/zenodo.25017021
%
% -------------------------------------------------------------------------
