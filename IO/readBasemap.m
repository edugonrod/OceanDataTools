function [ima,latvec,lonvec] = readBasemap(latlims,lonlims,maptype)
% READBASEMAP Read and crop a geographic basemap image.
%
%   ima = readBasemap(latlims,lonlims)
%   ima = readBasemap(latlims,lonlims,maptype)
%   [ima,latvec,lonvec] = readBasemap(...)
%
% Reads a basemap image using READBASEMAPIMAGE and crops it to the
% specified geographic region. The image is returned together with
% latitude and longitude vectors corresponding to its pixel centers.
%
% INPUTS
%   latlims
%       Latitude limits of the region to extract [min max].
%
%   lonlims
%       Longitude limits of the region to extract [min max].
%
%   maptype
%       (optional) Type of basemap to use. The default is 'satellite'.
%       See READBASEMAPIMAGE for available map types.
%
% OUTPUTS
%   ima
%       Cropped RGB image of the selected geographic region.
%
%   latvec
%       Latitude vector corresponding to the image rows.
%
%   lonvec
%       Longitude vector corresponding to the image columns.
%
% DESCRIPTION
%   The function reads a basemap image for the specified geographic
%   region using READBASEMAPIMAGE. The image is returned together with
%   latitude and longitude vectors defining the geographic coordinates
%   of the image pixel centers. The outputs can be used directly with
%   functions such as IMAGESC and PCOLOR.
%
%   Unlike READBLUEMARBLE, the basemap image is obtained through the
%   MATLAB basemap service and requires an internet connection.
%
% EXAMPLE
%   latlims = [19.2 19.6];
%   lonlims = [-99.3 -98.9];
%
%   [ima,latvec,lonvec] = readBasemap(latlims,lonlims);
%
%   imagesc(lonvec,latvec,ima)
%   axis xy
%
% SEE ALSO
%   READBASEMAPIMAGE, READBLUEMARBLE
%
% EGR 202608 + IA help

if nargin < 3 || isempty(maptype)
    maptype = 'satellite';
end

[ima,R] = readBasemapImage(maptype,latlims,lonlims);

x = R.XWorldLimits(1) + (0:size(ima,2)-1)*R.CellExtentInWorldX + R.CellExtentInWorldX/2;
y = R.YWorldLimits(2) - (0:size(ima,1)-1)*R.CellExtentInWorldY - R.CellExtentInWorldY/2;
x0 = mean(R.XWorldLimits);
y0 = mean(R.YWorldLimits);
[~,lonvec] = projinv(R.ProjectedCRS,x,repmat(y0,size(x)));
latvec = projinv(R.ProjectedCRS,repmat(x0,size(y)),y);
lonvec = lonvec(:);
latvec = latvec(:);
