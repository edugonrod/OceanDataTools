function [lats,lons] = createOceanPolygon(polygons,res)
%CREATEOCEANPOLYGON Create ocean polygons from user-defined geographic ROIs.
%
% Syntax
%   [lats,lons] = createOceanPolygon(polygons)
%   [lats,lons] = createOceanPolygon(polygons,res)
%
% Inputs
%   polygons
%       Cell array containing latitude and longitude coordinates defining
%       one or more geographic polygons: {lats,lons}. Multiple polygons
%       must be separated by NaN values.
%   res
%       GSHHG resolution: 'c','l','i','h','f'. Default is 'h'.
%
% Outputs
%   lats,lons
%       Latitude and longitude coordinates of the resulting ocean polygons.
%       Multiple polygons are separated by NaN values.
%
% Example
%   polygons = {[22 32 33 22 NaN 24 28 30 24],...
%             [-106 -115 -115 -106 NaN -108 -112 -110 -108]};
%   [lats,lons] = createOceanPolygon(polygons);
%
% EGR
% 20260911 + IA help

arguments
    polygons (1,2) cell
    res (1,1) string {mustBeMember(res,["c","l","i","h","f"])} = "h"
end

lats0 = polygons{1}(:);
lons0 = polygons{2}(:);
nanId = isnan(lats0) | isnan(lons0);
i0 = [1; find(nanId) + 1];
i1 = [find(nanId) - 1; numel(lats0)];
i0(i0 > numel(lats0)) = [];
i1(i1 < 1) = [];
lats = [];
lons = [];
warningState = warning('off','all');
cleanupObj = onCleanup(@()warning(warningState));
for k = 1:numel(i0)
    lats1 = lats0(i0(k):i1(k));
    lons1 = lons0(i0(k):i1(k));
    if isempty(lats1)
        continue
    end
    if lats1(1) ~= lats1(end) || lons1(1) ~= lons1(end)
        lats1(end+1) = lats1(1);
        lons1(end+1) = lons1(1);
    end
    latlims = [min(lats1), max(lats1)];
    lonlims = [min(lons1), max(lons1)];
    land = gshhgLand(latlims,lonlims,char(res));
    x = [];
    y = [];
    for j = 1:numel(land)
        x = [x;land(j).X(:);NaN];
        y = [y;land(j).Y(:);NaN];
    end
    poly0 = polyshape(lons1,lats1);
    polyLand = polyshape(x,y);
    polyOcean = subtract(poly0,polyLand);
    regionsOcean = regions(polyOcean);
    [~,ix] = max(arrayfun(@area,regionsOcean));
    [x,y] = boundary(regionsOcean(ix));
    nanId = isnan(x) | isnan(y);
    j0 = [1; find(nanId) + 1];
    j1 = [find(nanId) - 1; numel(x)];
    areas = zeros(numel(j0),1);
    for j = 1:numel(j0)
        areas(j) = polyarea(x(j0(j):j1(j)),y(j0(j):j1(j)));
    end
    [~,jx] = max(areas);
    x = x(j0(jx):j1(jx));
    y = y(j0(jx):j1(jx));

    lons = [lons;x;NaN];
    lats = [lats;y;NaN];
end

end
