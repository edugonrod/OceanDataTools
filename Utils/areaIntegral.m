function I = areaIntegral(field, lonvec, latvec, mask)
% AREAINTEGRAL Area integral on a regular latitude–longitude grid
%
%   I = areaIntegral(field, latvec, lonvec)
%   I = areaIntegral(field, latvec, lonvec, mask)
%
% Computes the spatial integral of a field defined on a regular
% latitude–longitude grid. Each grid cell is weighted by its physical
% surface area on the Earth.
%
% INPUT
%   field
%       Data array of size:
%           [ny nx]
%           [ny nx nt]
%
%   latvec
%       Latitude vector (ny)
%
%   lonvec
%       Longitude vector (nx)
%
%   mask
%       Optional logical mask (ny × nx)
%
% OUTPUT
%   I
%       Area integral of the field.
%
% DESCRIPTION
%   The area of each grid cell is computed as:
%
%       A = R² cos(lat) dlat dlon
%
%   where
%
%       R    Earth radius (6371 km)
%       lat  latitude
%       dlat latitude spacing
%       dlon longitude spacing
%
%   The result corresponds to the spatial integral:
%
%       I = Σ field × cell_area
%
% EXAMPLES
%
%   % Total heat content proxy
%   H = areaIntegral(sst, lat, lon);
%
%   % Time series of integrated chlorophyll
%   H = areaIntegral(chl, lat, lon);
%
%   % Masked region
%   H = areaIntegral(sst, lat, lon, mask);
%
% SEE ALSO
%   areaWeights
%
% OceanDataTools
% 20160306 EGR + IA help

if nargin < 4
    mask = [];
end

A = areaWeights(latvec,lonvec);

if ~isempty(mask)
    field(~mask) = NaN;
end

if ismatrix(field)
    I = nansum(field .* A,'all');
else
    A = repmat(A,1,1,size(field,3));
    I = squeeze(nansum(field .* A,[1 2]));
end
