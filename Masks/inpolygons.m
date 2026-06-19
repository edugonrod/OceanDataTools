function in = inpolygons(polygons, coords)
%INPOLYGONS Test points inside multiple NaN-separated polygons.
%
%   in = inpolygons(polygons, coords)
%
% Evaluates whether points lie inside one or more polygons defined by
% NaN-separated coordinate vectors.
%
% INPUTS
%   polygons   Polygon coordinates {latpoly, lonpoly}. Individual polygons
%              must be separated by NaN values.
%
%   coords     Query coordinates {lat, lon}. Coordinates may be vectors
%              or matrices. Vector inputs are expanded using NGRID.
%
% OUTPUT
%   in         Logical array indicating points inside each polygon.
%              in(:,:,k) corresponds to polygon k.
%              Coordinates follow the ODT convention {lat, lon}.%
% DESCRIPTION
%   Applies MATLAB's INPOLYGON to each NaN-separated polygon and returns
%   a logical mask for every polygon.
%
% NOTES
%   • Polygons must be separated by NaN values.
%   • Polygon orientation is corrected internally.
%
% EXAMPLE
%   in = inpolygons({latpoly, lonpoly}, {lat, lon});
%
% SEE ALSO
%   INPOLYGON, POLYSPLIT, POLYGONSTOMASK
%
% EGR 2024

latpoly = polygons{1};
lonpoly = polygons{2};

lat = coords{1};
lon = coords{2};

if isvector(lat) && isvector(lon)
    [lat, lon] = ngrid(lat, lon);
end

[xsplit, ysplit] = polysplit(lonpoly(:), latpoly(:));
[xsplit, ysplit] = poly2ccw(xsplit, ysplit);%corrige poligonos que no son ccw
isCw = ~ispolycw(xsplit, ysplit);%Aqui puse una negacion para que funcione EGR 20170819
np = find(isCw);% Number of polygons

in = zeros([size(lat), numel(np)]);
for P = 1:numel(np)
    xp = cell2mat(xsplit(P));
    yp = cell2mat(ysplit(P));
    lonlim = [min(xp) max(xp)];
    latlim = [min(yp) max(yp)];
    idx = lon >= lonlim(1) & lon <= lonlim(2) & lat >= latlim(1) & lat <= latlim(2);
    if any(idx(:))
        tmp = false(size(lat));
        tmp(idx) = inpolygon(lon(idx), lat(idx), xp, yp);
        in(:,:,P) = tmp;
    end
end
in = squeeze(logical(in));
