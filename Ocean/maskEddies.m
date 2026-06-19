function mask = maskEddies(eddies,lonvec,latvec)
% maskEddies Create masks for detected eddies.
%
% mask = maskEddies(eddies,lonvec,latvec)
%
% INPUT
%   eddies   structure array returned by eddydetect
%   lonvec   longitude vector
%   latvec   latitude vector
%
% OUTPUT
%   mask     logical array (ny × nx × nEddies) where each layer contains
%            the spatial mask of one eddy.
%
% DESCRIPTION
%   Each eddy contour is converted to a spatial mask using polygons2mask.
%
% REQUIREMENTS
%   polygons2mask
%
% OceanDataTools

x = [];
y = [];

for k = 1:numel(eddies)
    x = [x; eddies(k).contour(:,1); nan];
    y = [y; eddies(k).contour(:,2); nan];
end

if isempty(eddies)
    mask = false(numel(latvec),numel(lonvec),0);
    return
end

[~,mask] = polygonsToMask(x,y,lonvec,latvec, 0,'zeros','split');
