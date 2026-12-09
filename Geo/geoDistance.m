function [dist, cumdist, bearing] = geoDistance(lat, lon, mode, units)
% GEODISTANCE Great-circle distance on Earth using the Haversine formula
%
%   dist = geoDistance(lat, lon)
%   [dist, cumdist] = geoDistance(lat, lon)
%   [dist, cumdist, bearing] = geoDistance(lat, lon, 'alongtrack')
%
%   dist = geoDistance(lat, lon, mode)
%   dist = geoDistance(lat, lon, mode, units)
%
% INPUT
%   lat, lon
%       Latitude and longitude in degrees.
%       Vectors must have the same length and represent a geographic track.
%
% OPTIONAL
%   mode
%       'track'      distance between consecutive points (default)
%       'alongtrack' distance + cumulative distance + bearing
%       'matrix'     distance matrix between all points
%
%   units
%       'km'  kilometers (default)
%       'm'   meters
%       'nm'  nautical miles
%
% OUTPUT
%   dist
%       Distance between consecutive points (track modes) or distance matrix.
%
%   cumdist
%       Cumulative distance along track.
%       Returned only for 'track' and 'alongtrack'.
%
%   bearing
%       Initial bearing (azimuth) between consecutive points in degrees.
%       Returned only for 'alongtrack'.
%
% DESCRIPTION
%   Computes great-circle distances using the Haversine formula. The function
%   supports three modes:
%
%   'track'
%       Returns distances between consecutive points.
%
%   'alongtrack'
%       Returns segment distance, cumulative distance, and bearing.
%       Useful for transects and ship tracks.
%
%   'pairwise' or 'matrix'
%       Computes the full pairwise distance matrix.
%
%   The longitude difference is internally normalized to avoid dateline
%   crossing errors.
%
% EXAMPLES
%
%   % Distance between stations
%   d = geoDistance(lat, lon);
%
%   % Cumulative distance along track
%   [d, cd] = geoDistance(lat, lon);
%
%   % Distance and bearing along a transect
%   [d, cd, az] = geoDistance(lat, lon, 'alongtrack');
%
%   % Distance pairwise
%   D = geoDistance(lat, lon, 'pairwise');
%
%   % Distances in nautical miles
%   d = geoDistance(lat, lon, 'track', 'nm');
%
% NOTES
%
%   Earth model used:
%       WGS84 ellipsoid1
%
%   Longitude differences are normalized to [-π, π] to correctly handle
%   dateline crossings.
%
% SEE ALSO
%   deg2rad
%
% EGR 2026 + AI

if nargin < 3 || isempty(mode)
    mode = 'track';
end
if nargin < 4 || isempty(units)
    units = 'km';
end
% WGS84 ellipsoid
switch lower(units)
    case 'km'
        scale = 1e-3;
    case 'm'
        scale = 1;
    case 'nm'
        scale = 1 / 1852;
    otherwise
        error('Units must be ''km'', ''m'', or ''nm''.')
end
% ensure column vectors
lat = lat(:);
lon = lon(:);
if numel(lat) ~= numel(lon)
    error('lat and lon must have the same length.')
end
% convert to radians
lat = deg2rad(lat);
lon = deg2rad(lon);
switch lower(mode)
    case {'track','alongtrack'}
        dist = NaN(size(lat));
        valid = ~isnan(lat) & ~isnan(lon);
        ind = find(valid);
        bearing = NaN(size(lat));
        if ~isempty(ind)
            breaks = [1; find(diff(ind) > 1) + 1; numel(ind) + 1];
            for k = 1:numel(breaks)-1
                ii = ind(breaks(k):breaks(k+1)-1);
                if numel(ii) > 1
                    [d,b] = vincentyInverse(lat(ii(1:end-1)),lon(ii(1:end-1)),lat(ii(2:end)),lon(ii(2:end)));
                    dist(ii(1)) = 0;
                    dist(ii(2:end)) = d * scale;
                    if strcmpi(mode,'alongtrack')
                        bearing(ii(2:end)) = b;
                    end
                else
                    dist(ii) = 0;
                end
            end
        end
        if nargout >= 2
            cumdist = dist;
            for k = 1:numel(breaks)-1
                ii = ind(breaks(k):breaks(k+1)-1);
                if numel(ii) > 1
                    cumdist(ii) = [0; cumsum(dist(ii(2:end)))];
                end
            end
        else
            cumdist = [];
        end
        if ~strcmpi(mode,'alongtrack')
            bearing = [];
        end
    case {'matrix', 'pairwise'}
        n = numel(lat);
        dist = NaN(n);
        valid = ~isnan(lat) & ~isnan(lon);
        ind = find(valid);
        for i = 1:numel(ind)
            ii = ind(i);
            lat1 = lat(ii) * ones(size(ind));
            lon1 = lon(ii) * ones(size(ind));
            d = vincentyInverse(lat1,lon1,lat(ind),lon(ind));
            dist(ii,ind) = d(:)' * scale;
        end
        cumdist = [];
    bearing = [];
    otherwise
        error('Mode must be ''track'', ''alongtrack'', or ''matrix''.')
end
end

function [dist,bearing] = vincentyInverse(lat1,lon1,lat2,lon2)
% Vincenty inverse solution on the WGS84 ellipsoid
a = 6378137;
f = 1 / 298.257223563;
b = a * (1 - f);
U1 = atan((1-f) .* tan(lat1));
U2 = atan((1-f) .* tan(lat2));
sinU1 = sin(U1);
cosU1 = cos(U1);
sinU2 = sin(U2);
cosU2 = cos(U2);
L = mod(lon2-lon1+pi,2*pi)-pi;
Lambda = L;
for k = 1:100
    sinLambda = sin(Lambda);
    cosLambda = cos(Lambda);
    sinSigma = sqrt((cosU2.*sinLambda).^2 + (cosU1.*sinU2-sinU1.*cosU2.*cosLambda).^2);
    cosSigma = sinU1.*sinU2 + cosU1.*cosU2.*cosLambda;
    sigma = atan2(sinSigma,cosSigma);
    sinAlpha = cosU1.*cosU2.*sinLambda ./ sinSigma;
    cos2Alpha = 1 - sinAlpha.^2;
    cos2SigmaM = zeros(size(cos2Alpha));
    ind = cos2Alpha ~= 0;
    cos2SigmaM(ind) = cosSigma(ind) - 2*sinU1(ind).*sinU2(ind) ./ cos2Alpha(ind);
    C = f/16 .* cos2Alpha .* (4 + f.*(4-3*cos2Alpha));

    LambdaNew = L + (1-C).*f.*sinAlpha .* (sigma + C.*sinSigma .* ...
        (cos2SigmaM + C.*cosSigma.*(-1+2*cos2SigmaM.^2)));
    if all(abs(LambdaNew-Lambda) < 1e-12 | isnan(LambdaNew),'all')
        Lambda = LambdaNew;
        break
    end
    Lambda = LambdaNew;
end
sinLambda = sin(Lambda);
cosLambda = cos(Lambda);
sinSigma = sqrt((cosU2.*sinLambda).^2 + (cosU1.*sinU2-sinU1.*cosU2.*cosLambda).^2);
cosSigma = sinU1.*sinU2 + cosU1.*cosU2.*cosLambda;
sigma = atan2(sinSigma,cosSigma);
sinAlpha = cosU1.*cosU2.*sinLambda ./ sinSigma;
cos2Alpha = 1 - sinAlpha.^2;
cos2SigmaM = zeros(size(cos2Alpha));
ind = cos2Alpha ~= 0;
cos2SigmaM(ind) = cosSigma(ind) - 2*sinU1(ind).*sinU2(ind) ./ cos2Alpha(ind);
u2 = cos2Alpha .* (a^2-b^2) ./ b^2;
A = 1 + u2/16384 .* (4096 + u2.*(-768 + u2.*(320-175*u2)));
B = u2/1024 .* (256 + u2.*(-128 + u2.*(74-47*u2)));
deltaSigma = B.*sinSigma .* (cos2SigmaM + B/4 .* (cosSigma.*(-1+2*cos2SigmaM.^2) - ...
    B/6 .* cos2SigmaM.*(-3+4*sinSigma.^2) .* (-3+4*cos2SigmaM.^2)));
dist = b .* A .* (sigma-deltaSigma);
y = sinLambda .* cosU2;
x = cosU1.*sinU2 - sinU1.*cosU2.*cosLambda;
bearing = mod(rad2deg(atan2(y,x)),360);
dist(isnan(dist)) = 0;
bearing(isnan(bearing)) = 0;
end
