function [curlTau, ekmanPump, lonC, latC] = windStressCurl(xi, yi, u, v)
% windStressCurl Wind stress curl and Ekman pumping from wind vectors
%
%   [curlTau, ekmanPump, lonC, latC] = windStressCurl(xi, yi, u, v)
%
% Computes wind stress from wind velocity and derives the wind stress curl
% and Ekman pumping velocity on a geographic grid.
%
% INPUT
%   xi, yi
%       Longitude (xi) and latitude (yi) coordinates.
%       Can be vectors or 2D matrices.
%       If vectors are provided, they are internally expanded to a
%       latitude x longitude grid using ndgrid().
%
%   u, v
%       Zonal and meridional wind velocity components (m s^-1).
%       Dimensions must be:
%       [length(lat) x length(lon)]
%       or
%       [length(lat) x length(lon) x time]
%       where:
%       dim1 = latitude
%       dim2 = longitude
%       dim3 = time (optional)
%
% OUTPUT
%   curlTau
%       Curl of wind stress (N m^-3).
%       Computed on a centered grid with dimensions:
%       [length(lat)-1 x length(lon)-1]
%       or
%       [length(lat)-1 x length(lon)-1 x time]
%
%   ekmanPump
%       Ekman pumping velocity (m s^-1).
%       Positive values indicate upwelling.
%       Negative values indicate downwelling.
%
%   lonC, latC
%       Longitude and latitude vectors of the centered grid
%       where curl and Ekman pumping are evaluated.
%
% DESCRIPTION
%   The function performs the following steps:
%
%       1. Computes wind speed magnitude.
%       2. Estimates drag coefficient using Large & Pond (1981).
%       3. Computes wind stress components.
%       4. Calculates wind stress curl on a spherical Earth.
%       5. Computes Ekman pumping velocity.
%
%   Wind stress is computed as:
%
%       tau = rho_air * Cd * |U| * U
%
%   The curl is computed using geographic derivatives:
%
%       curl(tau) = d(tau_y)/dx - d(tau_x)/dy
%
%   where geographic distances are converted from degrees to meters
%   assuming a spherical Earth.
%
%   Ekman pumping velocity is computed as:
%
%       wE = curl(tau) / (rho_w * f)
%
%   where f is the Coriolis parameter.
%
% REFERENCES
%   Gill, A. E. (1982), Atmosphere-Ocean Dynamics.
%   Large, W. G. and Pond, S. (1981), J. Phys. Oceanogr.
%   Trenberth, K. E. et al. (1990), J. Phys. Oceanogr.
%
% EGR 2016 + IA

% Grid handling
if isvector(xi) && isvector(yi)
    % Force row/column convention
    lon = xi(:)';
    lat = yi(:);
    % Create grid (lat x lon)
    [yi, xi] = ndgrid(lat, lon);
else
    validateattributes(xi, {'numeric'}, {'2d'})
    validateattributes(yi, {'numeric'}, {'size', size(xi)})
    % Recover coordinate vectors
    lon = xi(1,:);
    lat = yi(:,1);
end
% Validate wind arrays
validateattributes(u, {'numeric'}, {'nonempty'})
validateattributes(v, {'numeric'}, {'size', size(u)})

% Allow 2D or 3D winds: lat x lon x time
if ndims(u) < 2 || ndims(u) > 3
    error('u and v must be 2D or 3D arrays.')
end
% Spatial dimensions must match grid
if size(u,1)~=length(lat) || size(u,2)~=length(lon)
    error('u and v must have size [length(lat) x length(lon) x time].');
end

% Constants
rho_air = 1.2;          % kg m^-3
rho_w   = 1025;         % kg m^-3
omega   = 7.292115e-5;  % Earth rotation (s^-1)
R       = 6371000;      % Earth radius (m)

% Wind stress (Large & Pond 1981)
wmag = hypot(u,v);
cd = zeros(size(wmag));
cd(wmag < 1) = 0.00218;
idx = wmag > 1 & wmag <= 3;
cd(idx) = (0.62 + 1.56 ./ wmag(idx)) * 0.001;
idx = wmag > 3 & wmag < 10;
cd(idx) = 0.00114;
idx = wmag >= 10;
cd(idx) = (0.49 + 0.065 .* wmag(idx)) * 0.001;
tau_x = rho_air .* cd .* wmag .* u;
tau_y = rho_air .* cd .* wmag .* v;

% Convert grid spacing to meters
dlat = diff(yi,1,1);
dlon = diff(xi,1,2);
dy = deg2rad(dlat) * R;
dx = deg2rad(dlon) .* R .*cosd(yi(:,1:end-1));

% Derivatives
% Expand metric terms if data are 3D
if ndims(u) == 3
    dx = reshape(dx, size(dx,1), size(dx,2), 1);
    dy = reshape(dy, size(dy,1), size(dy,2), 1);
end
dtauy_dx = diff(tau_y,1,2) ./ dx;
dtaux_dy = diff(tau_x,1,1) ./ dy;

% Center grid
dtauy_dx = dtauy_dx(1:end-1,:,:);
dtaux_dy = dtaux_dy(:,1:end-1,:);
curlTau = dtauy_dx - dtaux_dy;
% Center coordinates
lonC = (lon(1:end-1) + lon(2:end))/2;
latC = (lat(1:end-1) + lat(2:end))/2;

% Ekman pumping
f = 2 * omega .* sind(latC);
% Expand Coriolis parameter if 3D
if ndims(curlTau) == 3
    f = reshape(f, size(f,1), size(f,2), 1);
end
ekmanPump = curlTau ./ (rho_w .* f);
% Avoid equatorial singularity
ekmanPump(abs(f) < 1e-10) = NaN;
