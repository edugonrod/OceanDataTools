function [mask,in] = polygonsToMask(vectors, polygons,options)
%POLYGONSTOMASK Create grid mask from geographic polygons
%
%   mask = polygonsToMask(vectors,polygons)
%
%   mask = polygonsToMask(vectors,polygons,Name=Value)
%
%   [mask,in] = polygonsToMask(...)
%
%   Creates a spatial mask from one or more geographic polygons on a
%   regular latitude-longitude grid.
%
%   INPUTS
%
%   vectors
%       Cell array {latvec,lonvec} defining the grid. The dimension order
%       follows the ODT convention: A(lat,lon).
%
%   polygons
%       Cell array {latpoly,lonpoly} containing polygon coordinates.
%       Multiple polygons must be separated by NaN values.
%
%   NAME-VALUE ARGUMENTS
%
%   reducetol
%       Tolerance for polygon simplification using REDUCEM.
%       Default: 0
%
%   masktype
%       Controls the values inside and outside the polygons:
%
%       "zeros" (default)
%           inside = 0, outside = NaN
%
%       "nans"
%           inside = NaN, outside = 0
%
%   maskmode
%       Controls how multiple polygons are returned:
%
%       "merged" (default)
%           All polygons are combined into one 2-D mask.
%
%       "split"
%           One 2-D mask is returned for each polygon in a 3-D array.
%
%       "groups"
%           A 2-D array containing the polygon index at each grid point.
%           Zero indicates points outside all polygons. Particularly useful
%           for computing statistics independently for each polygon.
%           For overlapping polygons, the first polygon takes precedence.
%
%   OUTPUTS
%
%   mask
%       Numeric mask with the same spatial dimensions as the grid.
%       In "split" mode, the third dimension corresponds to polygons.
%
%   in
%       Logical mask identifying grid points inside the polygons.
%       Dimensions follow MASKMODE.
%
%   NOTES
%
%   Polygon coordinates are mapped to continuous grid indices before
%   rasterization with POLY2MASK.
%
%   With MASKMODE="split", individual masks can be combined into the
%   equivalent merged mask using:
%
%       min(maskp,[],3,"omitnan")
%
%   for MASKTYPE="zeros", or MAX instead of MIN for MASKTYPE="nans".
%
%   SEE ALSO
%
%   POLY2MASK
%   REDUCEM
%   INPOLYGON
%
% EGR 202601 with IA assistance

arguments
    vectors (1,2) cell
    polygons (1,2) cell
    options.reducetol (1,1) double = 0
    options.masktype (1,1) string {mustBeMember(options.masktype,["zeros","nans"])} = "zeros"
    options.maskmode (1,1) string {mustBeMember(options.maskmode,["merged","split","groups"])} = "merged"
end

latpoly = polygons{1};
lonpoly = polygons{2};
latvec = vectors{1};
lonvec = vectors{2};

rows = numel(latvec);
cols = numel(lonvec);

if options.reducetol > 0
    [latpoly,lonpoly] = reducem(latpoly(:),lonpoly(:),options.reducetol);
end

[xsplit, ysplit] = polysplit(lonpoly, latpoly);
npolys = numel(xsplit);

if options.maskmode == "split"
    in = false(rows,cols,npolys);
elseif options.maskmode == "groups"
    in = false(rows,cols);
    mask = zeros(rows,cols);
else
    in = false(rows,cols);
end

for i = 1:npolys
    xp = xsplit{i};
    yp = ysplit{i};
    lonlim = [min(xp) max(xp)];
    latlim = [min(yp) max(yp)];
    ic = find(lonvec >= lonlim(1) & lonvec <= lonlim(2));
    ir = find(latvec >= latlim(1) & latvec <= latlim(2));
    if isempty(ir) || isempty(ic)
        continue
    end
    icp = interp1(lonvec,1:numel(lonvec),xp,'linear','extrap');
    irp = interp1(latvec,1:numel(latvec),yp,'linear','extrap');
    icp = icp-ic(1)+1;
    irp = irp-ir(1)+1;
    if numel(ic) < 2 || numel(ir) < 2
        continue
    end
    localmask = poly2mask(icp,irp,numel(ir),numel(ic));
    if options.maskmode == "split"
        tmp = false(rows,cols);
        tmp(ir,ic) = localmask;
        in(:,:,i) = tmp;
    elseif options.maskmode == "groups"
        tmp = mask(ir,ic);
        tmp(localmask & tmp == 0) = i;
        mask(ir,ic) = tmp;
        in(ir,ic) = in(ir,ic) | localmask;
    else
        in(ir,ic) = in(ir,ic) | localmask;
    end
end

if options.maskmode ~= "groups"
    switch options.masktype
        case "zeros"
            mask = zeros(size(in));
            mask(~in) = nan;
        case "nans"
            mask = nan(size(in));
            mask(~in) = 0;
    end
end
