function [lon,lat] = geoCircle(center,radius,varargin)
%GEOCIRCLE Generate coordinates of a geographic circle.
%
% Syntax
%   [lon,lat] = geoCircle(center,radius)
%   [lon,lat] = geoCircle(...,Name,Value)
%
% Description
%   geoCircle generates longitude and latitude coordinates of a circle
%   centered at a geographic location. The circle is approximated by a
%   polygon defined by equally spaced points.
%
% Inputs
%   center
%       Two-element vector defining the circle center:
%
%           [latitude longitude]
%
%   radius
%       Circle radius. Units depend on the 'units' parameter.
%
% Name-Value Parameters
%
%   'npoints'
%       Number of points used to approximate the circle.
%       Must be >= 3. Default: 50.
%
%   'units'
%       Units for radius:
%
%           'km'   kilometers (default)
%           'm'    meters
%           'nm'   nautical miles
%           'deg'  degrees
%
%   'correctLatitude'
%       Logical flag indicating whether longitude distances are corrected
%       by cos(latitude) to account for meridian convergence.
%       Default: true.
%
%   'closeCircle'
%       Logical flag indicating whether the first point is repeated at
%       the end to close the circle. Default: true.
%
% Outputs
%   lon
%       Longitude coordinates of the generated circle.
%
%   lat
%       Latitude coordinates of the generated circle.
%
% Notes
%   Longitudes are wrapped to the interval [-180,180]. If the circle
%   extends beyond ±90° latitude, latitude values are clipped and a
%   warning is issued.
%
% Examples
%
%   % Circle of 100 km radius
%   [lon,lat] = geoCircle([24.1 -110.3],100);
%   plot(lon,lat)
%
%   % Circle in nautical miles
%   [lon,lat] = geoCircle([24.1 -110.3],50,'units','nm');
%
%   % Open circle
%   [lon,lat] = geoCircle([24.1 -110.3],100,'closeCircle',false);
%
% See also
%   KM2DEG

p = inputParser;
addRequired(p,'center',@(lon)isnumeric(lon) && numel(lon)==2);
addRequired(p, 'radius', @(lon) isnumeric(lon) && isscalar(lon) && lon>0);
addParameter(p, 'npoints', 50, @(lon) isnumeric(lon) && isscalar(lon) && lon>=3);
addParameter(p, 'units', 'km', @(lon) ismember(lon, {'km', 'm', 'nm', 'deg'}));
addParameter(p, 'correctLatitude', true, @islogical);
addParameter(p, 'closeCircle', true, @islogical);
parse(p,center,radius,varargin{:});
lat = center(1);
lon = center(2);

% Convert radius to degrees
switch p.Results.units
    case 'km'
        radius_deg = km2deg(radius);
    case 'm'
        radius_deg = km2deg(radius/1000);
    case 'nm'  % nautical miles
        radius_deg = km2deg(radius * 1.852);
    case 'deg'
        radius_deg = radius;
end

% Generate angles
th = linspace(0, 2*pi, p.Results.npoints+1)';
if ~p.Results.closeCircle
    th(end) = [];
end

% Latitude correction
if p.Results.correctLatitude && abs(lat) > 1
    lat_correction = 1 / cosd(lat);
else
    lat_correction = 1;
end

% Calculate points
lon = lon + (radius_deg * cos(th) * lat_correction);
lat = lat + (radius_deg * sin(th));

% Handle antimeridian
lon = mod(lon + 180, 360) - 180;

% Handle poles
if any(abs(lat) > 90)
    warning('GEOCIRCLE:poleCrossing', 'Circle extends beyond 90° latitude');
    lat = max(min(lat, 90), -90);
end

