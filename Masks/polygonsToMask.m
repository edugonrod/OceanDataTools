function [mask,in] = polygonsToMask(polygons,coords,reducetol,masktype,maskmode)
%POLYGONSTOMASK Create grid mask from geographic polygons
%
%   mask = polygonsToMask(polygons, coords)
%
%   mask = polygonsToMask(polygons, coords, ...
%       reducetol, masktype, maskmode)
%
%   [mask, in] = polygonsToMask(...)
%
%   Creates a spatial mask from one or more geographic polygons on a
%   regular grid.
%
%   Polygon coordinates and grid coordinates are provided as cell arrays
%   following the same dimension order used throughout ODT:
%
%       {lat, lon}
%
%   Multiple polygons must be separated by NaN values.
%
%   When MASKMODE = 'split', each NaN-separated polygon is stored
%   independently, which is useful for regional statistics or
%   polygon-based extraction.
%
% INPUTS
%
%   polygons
%       Polygon coordinates:
%
%           {latpoly, lonpoly}
%
%       Multiple polygons must be separated by NaN values.
%
%   coords
%       Grid coordinate vectors:
%
%           {latvec, lonvec}
%
%       Coordinates follow the same order as matrix dimensions:
%
%           A(lat, lon)
%
%   reducetol
%       Optional tolerance for polygon simplification using REDUCEM.
%
%       Default:
%
%           0
%
%   masktype
%       Optional string controlling mask values:
%
%           'zeros' (default)
%               inside  = 0
%               outside = NaN
%
%           'nans'
%               inside  = NaN
%               outside = 0
%
%   maskmode
%       Optional string controlling polygon behavior:
%
%           'merged' (default)
%               all polygons combined into a single mask
%
%           'split'
%               one independent mask per polygon
%
% OUTPUTS
%
%   mask
%       Numeric mask with configurable values inside polygons.
%       Size depends on MASKMODE:
%
%           'merged'
%               size(mask) = [length(latvec), length(lonvec)]
%
%           'split'
%               size(mask) = [length(latvec), length(lonvec), npolygons]
%
%   in
%       Logical mask indicating points located inside polygon regions.
%       Size depends on MASKMODE:
%
%           'merged'
%               size(in) = [length(latvec), length(lonvec)]
%               All polygons are merged into a single mask.
%
%           'split'
%               size(in) = [length(latvec), length(lonvec), npolygons]
%               Each polygon is stored independently:
%                   in(:,:,k)
%               corresponds to polygon k.
%
% DESCRIPTION
%
%   The function converts one or more geographic polygons into a mask
%   defined on a regular latitude-longitude grid.
%
%   Polygon coordinates are first mapped to the nearest grid cells and
%   converted into raster masks using POLY2MASK.
%
%   Multiple polygons can be merged into a single mask or stored
%   independently using MASKMODE = 'split'.
%
% EXAMPLES
%
%   % Single merged mask
%   [mask, in] = polygonsToMask({latpoly, lonpoly}, {latvec, lonvec});
%
%   % Apply mask to a map
%   sstmasked = sst + mask;
%
%   % Extract values inside region
%   vals = sst(in);
%
%   % Independent masks for multiple polygons
%   [mask, in] = polygonsToMask({latpoly, lonpoly}, {latvec, lonvec}, 0, 'zeros', 'split');
%
%   imagesc(sum(in,3))
%
% NOTES
%
%   Coordinates must follow the ODT convention:
%
%       {latvec, lonvec}
%   corresponding to:
%       A(lat, lon)
%
%   Polygons must be provided as:
%       {latpoly, lonpoly}
%
%   Individual polygons must be separated by NaN values.
%
% SEE ALSO
%
%   POLY2MASK
%   REDUCEM
%   INPOLYGON
%
% EGR 202601 with IA assistance

if numel(polygons) ~= 2
    error('polygons must be {latpoly, lonpoly}.')
end

if numel(coords) ~= 2
    error('coords must be {latvec, lonvec}.')
end

if nargin < 3
    reducetol = 0;
end

if nargin < 4
    masktype = 'zeros';
end
masktype = lower(masktype);

if ~ismember(masktype,{'zeros','zero','z','nans','nan','n'})
    error('Invalid masktype.')
end

if nargin < 5
    maskmode = 'merged';
end
maskmode = lower(maskmode);

if ~ismember(maskmode,{'merged','split'})
    error('maskmode must be ''merged'' or ''split''.')
end

latpoly = polygons{1};
lonpoly = polygons{2};
latvec = coords{1};
lonvec = coords{2};

rows = numel(latvec);
cols = numel(lonvec);

if reducetol > 0
    [latpoly, lonpoly] = reducem(latpoly(:), lonpoly(:), reducetol);
end

[xsplit, ysplit] = polysplit(lonpoly, latpoly);
npolys = numel(xsplit);
if strcmpi(maskmode,'split')
    in = false(rows, cols, npolys);
else
    in = false(rows, cols);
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

    [~, icp] = min(abs(lonvec(ic) - xp(:)'), [], 1);
    [~, irp] = min(abs(latvec(ir) - yp(:)'), [], 1);
    if numel(ic) < 2 || numel(ir) < 2
        continue
    end
    localmask = poly2mask(icp, irp, numel(ir), numel(ic));
    if strcmpi(maskmode,'split')
        tmp = false(rows, cols);
        tmp(ir, ic) = localmask;
        in(:,:,i) = tmp;
    else
        in(ir, ic) = in(ir, ic) | localmask;
    end
end

switch masktype
    case {'zeros', 'zero', 'z'}
        mask = zeros(size(in));
        mask(~in) = nan;
    case {'nans', 'nan', 'n'}
        mask = nan(size(in));
        mask(~in) = 0;
end
