function [dFdx, dFdy] = geoGradient(F, vectors)
%GEOGRADIENT Spatial gradient on a latitude–longitude grid
%
% Syntax
%   [dFdx,dFdy] = geoGradient(F,vectors)
%
% Description
%   geoGradient computes horizontal gradients of a field defined on a
%   regular latitude–longitude grid, returning derivatives in physical
%   units (per meter).
%
% Inputs
%   F
%       Field of size [ny nx] or [ny nx nt].
%
%   vectors
%       Cell array containing grid vectors:
%
%           {latvec,lonvec}
%
% Outputs
%   dFdx
%       Zonal gradient ∂F/∂x (per meter).
%
%   dFdy
%       Meridional gradient ∂F/∂y (per meter).
%
% Description
%   MATLAB's gradient function assumes Cartesian coordinates. For
%   latitude–longitude grids, grid spacing varies with latitude.
%
%   Distances are computed as:
%
%       dx = R cos(lat) dlon
%       dy = R dlat
%
%   where:
%
%       R = Earth radius = 6371000 m
%
%   Longitude spacing is corrected independently for each latitude row.
%
% Examples
%
%   % Sea surface temperature gradient
%   [dTdx,dTdy] = geoGradient(sst,{latvec,lonvec});
%
%   % 3D field (lat x lon x time)
%   [dUdx,dUdy] = geoGradient(u,{latvec,lonvec});
%
% See also
%   gradient
%
% OceanDataTools
% 
% 20260306 EGR + IA help

latvec = vectors{1};
lonvec = vectors{2};
R = 6371000;
dlon = deg2rad(mean(diff(lonvec)));
dlat = deg2rad(mean(diff(latvec)));
dy = R * dlat;
[dFdy,dFdx] = gradient(F,dy,1);
dx = R * cosd(latvec(:)) * dlon;
if ismatrix(F)
    dFdx = dFdx ./ dx;
else
    dFdx = dFdx ./ reshape(dx,[],1,1);
end

