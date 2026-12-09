function [hovdata, ycoords, xcoords] = hovmollerData(data, coords, points, options)
%HOVMOLLERDATA Extracts data for a Hovmöller diagram.
%   [HOVDATA, YCOORDS, XCOORDS] = HOVMOLLERDATA(DATA, COORDS, POINTS)
%   extracts data along a transect and returns the data and the
%   coordinates of the two dimensions selected for the diagram.
%
%   [...] = HOVMOLLERDATA(..., Dims=DIMS) specifies the dimensions
%   to represent, with DIMS(1) corresponding to the Y axis and
%   DIMS(2) corresponding to the X axis. The default is
%   [1, ndims(DATA)].
%
%   [...] = HOVMOLLERDATA(..., Depth=DEPTH) selects the specified
%   depth index or indices in four-dimensional data.
%
%   [...] = HOVMOLLERDATA(..., Time=TIME) selects the specified
%   time index or indices in four-dimensional data.
%
%   INPUTS:
%      DATA   - Numeric array with three or four dimensions.
%      COORDS - Cell array containing one coordinate vector per
%               dimension. The first two vectors are latitude and
%               longitude, respectively.
%      POINTS - N-by-2 matrix of transect points in [latitude,
%               longitude] order.
%
%   OUTPUTS:
%      HOVDATA  - Data extracted along the transect.
%      YCOORDS  - Coordinates associated with the Y dimension.
%      XCOORDS  - Coordinates associated with the X dimension.
%
%   EGR 20261024 + IA help
%

arguments
    data {mustBeNumeric}
    coords (1,:) cell
    points (:,:) double
    options.Dims (1,2) double = [1, ndims(data)]
    options.Depth = []
    options.Time = []
end

nd = ndims(data);
if nd < 3 || nd > 4
    error('Data must have 3 to 4 dimensions.')
end
dims = options.Dims;
if any(dims < 1 | dims > nd) || dims(1) == dims(2)
    error('Dims must specify two distinct valid dimensions.')
end
if numel(coords) ~= nd
    error('The number of coordinate vectors must match the data dimensions.')
end

if ~isempty(options.Depth)
    data = data(:,:,:,options.Depth);
    data = squeeze(data);
elseif ~isempty(options.Time)
    data = data(:,:,options.Time,:);
end

ix = transectToIndex(size(data), coords(1:2), points, "transect", dims(1));
hovdata = data(ix);
ycoords = coords{options.Dims(1)};
xcoords = coords{options.Dims(2)};
