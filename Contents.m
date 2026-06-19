% OceanDataTools (ODT)
% MATLAB toolbox for oceanographic data analysis and visualization
%
% Author:
%   Eduardo Gonzalez Rodriguez
%   CICESE
%
% Version:
%   2.1.0
%
% Highlights:
%   - Standardized lat/lon coordinate conventions
%   - Modernized spatial-function APIs using coordinate cell arrays
%   - Improved documentation and examples
%   - Bug fixes and internal optimizations
%
% -------------------------------------------------------------------------
% GEO (Geographic utilities)
%
%   cropGrid            - Crop gridded datasets using coordinate limits
%   cropShapefile       - Crop shapefile structures to geographic limits
%   geoCircle           - Generate geographic circle coordinates
%   geoDistance         - Great-circle and cumulative distance
%   geoGradient         - Gradient on geographic grids
%   gshhgLand           - Extract land polygons from GSHHG database
%   kmToDeg             - Convert kilometers to degrees
%   krigingGeo          - Geographic kriging interpolation
%   llToIndex           - Convert lat/lon coordinates to grid indices
%   seasonDates         - Compute astronomical season dates
%
% -------------------------------------------------------------------------
% GRAPHICS (Visualization utilities)
%
%   colorbarLabel       - Add label to colorbar
%   drawPoints          - Draw styled point markers
%   fancyFrame          - Add decorative axes frame
%   gifWriter           - Create animated GIFs from figures
%   imagescNaN          - Display images preserving NaN transparency
%   logbar              - Logarithmic colorbar
%   minorticks          - Enable minor ticks on axes
%   plotBand            - Plot shaded confidence bands
%   plotSeasons         - Plot seasonal background shading
%   quiverColor         - Colored vector field plots
%   shadeAnomaly        - Highlight anomalies relative to baseline
%   splitXtickLabels    - Split x-axis tick labels into multiple rows
%
% -------------------------------------------------------------------------
% MASKS (Polygon and geographic masking)
%
%   drawGeoPolygons     - Interactive polygon drawing
%   inpolygons          - Multi-polygon point inclusion test
%   optimizePolygons    - Optimize polygon structures for fast plotting
%   polygonsToMask      - Convert polygons to raster masks
%
% -------------------------------------------------------------------------
% OCEAN (Oceanographic analysis)
%
%   bruntVaisala        - Brunt-Vaisala frequency
%   detectEddies        - Eddy detection from SSH fields
%   detectFronts        - Ocean front detection
%   detectMHW           - Marine heatwave detection
%   dirToUV             - Convert direction and magnitude to vectors
%   eddyStats           - Eddy statistics
%   geostrophicVelocity - Geostrophic velocity from SSH
%   maskEddies          - Convert eddy contours to masks
%   mixedLayerDepth     - Mixed layer and pycnocline depth
%   okuboWeiss          - Okubo-Weiss parameter
%   profileStructure    - Vertical profile diagnostics
%   relativeVorticity   - Relative vorticity
%   rossbyRadius        - Rossby deformation radius
%   stratification      - Water column stratification
%   trackEddies         - Eddy trajectory tracking
%   tsDiagram           - Temperature-salinity diagram
%   uvExtreme           - Extract vectors at extreme speeds
%   uvToAngle           - Vector direction and magnitude
%   uvToDir             - Convert velocity components to direction
%   uvToWindDir         - Convert velocity components to wind direction
%   waterMasses         - Water mass classification and analysis
%   windDirToDeg        - Convert wind direction strings to degrees
%   windStressCurl      - Wind stress curl and Ekman pumping
%   windrose            - Wind rose diagram
%
% -------------------------------------------------------------------------
% IO (Data input/output utilities)
%
%   findFiles           - Recursive file search utility
%   infoOceanNc         - Inspect oceanographic NetCDF metadata
%   readBluemarble      - Read NASA Blue Marble imagery
%   readOceanNC         - Read oceanographic NetCDF datasets
%
% -------------------------------------------------------------------------
% STATS (Statistical analysis)
%
%   cumStats            - Incremental statistics accumulator
%   eofAnalysis         - Empirical orthogonal function analysis
%   findPeriods         - Harmonic period detection in time series
%   fitProfileIntegral  - Vertical profile fitting and integration
%   getClimatology      - Compute climatological fields
%   groupStats          - Group-based statistical summaries
%   initClimatology     - Initialize climatology datasets
%   initStats           - Initialize incremental statistics
%   jenksbreaks         - Jenks natural breaks classification
%   reconstructPeriods  - Reconstruct signals from harmonic periods
%   resampleTime        - Temporal aggregation and resampling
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
%   index2Dto3D         - Convert 2D indices to 3D indices
%   indexDates          - Find indices corresponding to dates
%   indexGroups         - Find start/end indices of groups
%   isentire            - Test if values are integers
%   iseven              - Test even numbers
%   isodd               - Test odd numbers
%   minmax              - Minimum and maximum values with indices
%   rotateCoords        - Rotate coordinate systems
%   sub2ind3d           - Linear indexing for 3D arrays
%   toPercent           - Normalize data to percentages
%   transectToIndex     - Convert transects to grid indices
%   unpackstruct        - Unpack struct fields into variables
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
%   https://doi.org/10.5281/zenodo.19115529

% -------------------------------------------------------------------------
