function in = inpolygons(vectors,polygons)
%INPOLYGONS Test points inside multiple NaN-separated polygons
%
%   in = inpolygons(vectors,polygons)
%
%   Tests whether grid points lie inside one or more geographic polygons.
%   Multiple polygons must be separated by NaN values.
%
%   INPUTS
%
%   vectors
%       Cell array {lat,lon} containing query coordinates. Vector inputs
%       are expanded to a 2-D grid following the ODT convention A(lat,lon).
%
%   polygons
%       Cell array {latpoly,lonpoly} containing polygon coordinates.
%       Multiple polygons must be separated by NaN values.
%
%   OUTPUTS
%
%   in
%       Logical array with one 2-D mask per polygon:
%       in(:,:,k) identifies points inside polygon k.
%
%   NOTES
%
%   A bounding box is used to limit the points passed to INPOLYGON.
%
%   SEE ALSO
%
%   INPOLYGON
%   POLYSPLIT
%   POLYGONSTOMASK
%
% EGR 2026 with IA assistance

arguments
    vectors (1,2) cell
    polygons (1,2) cell
end

lat = vectors{1};
lon = vectors{2};
latpoly = polygons{1};
lonpoly = polygons{2};

if isvector(lat) && isvector(lon)
    [lat,lon] = ndgrid(lat,lon);
end

[xsplit,ysplit] = polysplit(lonpoly(:),latpoly(:));
npolys = numel(xsplit);

in = false([size(lat),npolys]);
for i = 1:npolys
    xp = xsplit{i};
    yp = ysplit{i};
    lonlim = [min(xp) max(xp)];
    latlim = [min(yp) max(yp)];
    idx = lon >= lonlim(1) & lon <= lonlim(2) & lat >= latlim(1) & lat <= latlim(2);
    if any(idx(:))
        tmp = false(size(lat));
        tmp(idx) = inpolygon(lon(idx),lat(idx),xp,yp);
        in(:,:,i) = tmp;
    end
end