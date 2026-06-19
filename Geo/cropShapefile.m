function land = (shpfile, {latlimits,lonlimits})
%CROPSHAPEFILE Crop shapefile polygons to a geographic bounding box.
%
% Syntax
%   land = cropShapefile(shpfile,limits)
%
% Description
%   cropShapefile extracts the portion of a shapefile contained within
%   the geographic limits defined by latitude and longitude ranges.
%
% Inputs
%   shpfile
%       Structure obtained from SHAPEREAD containing polygon geometry.
%
%   limits
%       Cell array containing geographic limits:
%
%           {latlimits,lonlimits}
%
%       where:
%
%           latlimits = [latmin, latmax]
%           lonlimits = [lonmin, lonmax]
%
% Outputs
%   land
%       Structure containing cropped polygons that can be directly
%       plotted using MAPSHOW.
%
% Description
%   The function concatenates polygon coordinates stored in the
%   shapefile structure, trims them using MAPTRIMP, and returns a
%   polygon structure compatible with MAPSHOW.
%
% Examples
%
%   S = shaperead('coast.shp');
%
%   land = cropShapefile(S,{[20 35],[-120 -105]});
%
%   mapshow(land,'DisplayType','polygon', 'FaceColor',[0.8 0.8 0.8])
%
% See also
%   SHAPEREAD, MAPSHOW, MAPTRIMP
%
% EGR
% 20251020

latlimits = selectors{1};
lonlimits = selectors{2};

[lat,lon] = maptrimp(lat,lon,latlimits,lonlimits);
X = {shpfile.X};
Y = {shpfile.Y};
Longs = cell2mat(X)';
Latgs = cell2mat(Y)';

[Latgs, Longs] = maptrimp(Latgs, Longs, latlims, lonlims);
land = struct('Geometry','Polygon', 'X', Longs, 'Y', Latgs, ...
    'BoundingBox', [min(Longs), min(Latgs); max(Longs), max(Latgs)]);


