function land = gshhgLand(latlims, lonlims, res)
% GSHHGLAND Extract land polygons from the GSHHG shoreline database.
%
%   land = gshhgLand(latlims, lonlims)
%   land = gshhgLand(latlims, lonlims, res)
%
% Returns land polygons from the GSHHG (Global Self-consistent
% Hierarchical High-resolution Geography) shoreline database within the
% specified latitude and longitude limits.
%
% INPUTS
%   latlims
%       Two-element vector with latitude limits:
%
%           [minlat maxlat]
%
%   lonlims
%       Two-element vector with longitude limits:
%
%           [minlon maxlon]
%
%   res
%       GSHHG shoreline resolution:
%
%           'c'  crude
%           'l'  low
%           'i'  intermediate
%           'h'  high (default)
%           'f'  full
%
% OUTPUT
%   land
%       Structure array of land polygons compatible with MAPSHOW,
%       GEOSHOW, and PATCH. Each element contains:
%
%           .Geometry     'Polygon'
%           .X            longitude coordinates
%           .Y            latitude coordinates
%           .BoundingBox  polygon bounding box
%
% DESCRIPTION
%   GSHHGLAND reads shoreline polygons from the GSHHG database using the
%   selected resolution and extracts only Level 1 features (land masses).
%   Polygons are trimmed to the requested geographic limits using
%   MAPTRIMP and returned in a format suitable for plotting.
%
% REQUIREMENTS
%   • The GSHHG shoreline database must be available in the MATLAB path.
%   • Requires the function GSHHS for reading binary shoreline files.
%
% EXAMPLE
%   latlims = [15 35];
%   lonlims = [-120 -100];
%
%   land = gshhgLand(latlims, lonlims, 'i');
%
%   figure
%   mapshow(land)
%
% NOTES
%   • Only Level 1 polygons (land masses) are extracted.
%   • Lakes, rivers, and other hierarchical shoreline levels are ignored.
%
% EGR 201206
% egonzale@cicese.mx

if nargin < 3 || isempty(res)
    res = 'h'; %default
end

resfile = strcat('gshhs_', res, '.b');
S = gshhs(resfile, latlims, lonlims);
nvs = [S.Level];
Sn = S(nvs==1); % 1 = land
Longs = cell2mat({Sn.Lon})';
Latgs = cell2mat({Sn.Lat})';
[Latgs, Longs] = maptrimp(Latgs, Longs, latlims, lonlims);

valid = find(~isnan(Latgs));
ini = valid(logical([1; diff(valid) > 1]));
fin = valid(logical([diff(valid)>1; 1]));
n = numel(ini);
land(n,1).Geometry = ''; % Preallocate struct array
land(n,1).X = [];
land(n,1).Y = [];
land(n,1).BoundingBox = [];
for P = 1:n
    lons = Longs(ini(P):fin(P));
    lats = Latgs(ini(P):fin(P));
    land(P).X = [lons(:); nan]'; %separa poligonos con nans
    land(P).Y = [lats(:); nan]';
    land(P).Geometry = 'Polygon';
    land(P).BoundingBox = [min(lons), min(lats); max(lons), max(lats)];
end

