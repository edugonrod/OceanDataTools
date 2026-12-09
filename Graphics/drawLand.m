function [land,h] = drawLand(latlims,lonlims,res,color)
% DRAWLAND Draw land polygons from the GSHHG shoreline database.
%
%   drawLand
%   drawLand(latlims,lonlims)
%   drawLand(latlims,lonlims,res)
%   drawLand(latlims,lonlims,res,color)
%
%   land = drawLand(...)
%   [land,h] = drawLand(...)
%
% Draws land polygons from the GSHHG (Global Self-consistent
% Hierarchical High-resolution Geography) shoreline database.
%
% If latitude and longitude limits are not provided, the current axis
% limits are used:
%
%   lonlims = xlim
%   latlims = ylim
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
%   color
%       RGB color of land polygons.
%
%       Default:
%
%           [0.78 0.76 0.72]
%
% OUTPUT
%   land
%       Structure array of land polygons compatible with MAPSHOW,
%       GEOSHOW, and PATCH.
%
%   h
%       Handle to the polygon object created by MAPSHOW.
%
% DESCRIPTION
%   DRAWLAND extracts land polygons using GSHHGLAND and plots them using
%   MAPSHOW. Original axis limits are preserved after plotting.
%
% REQUIREMENTS
%   • Requires GSHHGLAND.
%   • Requires the GSHHG shoreline database in the MATLAB path.
%
% EXAMPLE
%   imagesc(lon,lat,sst)
%   axis xy
%   drawLand
%
%   figure
%   worldmap([15 35],[-120 -100])
%   drawLand([15 35],[-120 -100],'i')
%   EGR 202605 + IA

if nargin < 2 || isempty(latlims) || isempty(lonlims)
    lonlims = xlim;
    latlims = ylim;
end

if nargin < 3 || isempty(res)
    res = 'h';
end

if nargin < 4 || isempty(color)
    color = [0.78 0.76 0.72];
end

land = gshhgLand(latlims,lonlims,res);
ho = ishold;
if ~ho
    hold on
end

h = mapshow(land,'DisplayType','polygon','FaceColor',color);
set(get(get(h,'Annotation'),'LegendInformation'),'IconDisplayStyle','off');
xlim(lonlims)
ylim(latlims)
daspect([1 1 1])

if ~ho
    hold off
end

if nargout == 0
    clear land
end
