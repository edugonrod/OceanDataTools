function ix3dlin = index2Dto3D(idx2dlin, sizemat, nlayers)
% INDEX2DTO3D Expand 2D linear indices into 3D linear indices across layers.
%
%   ix3dlin = index2Dto3D(idx2dlin, sizemat)
%   ix3dlin = index2Dto3D(idx2dlin, sizemat, nlayers)
%
% Converts linear indices referring to a 2D grid into corresponding linear
% indices in a 3D array formed by stacking identical 2D grids along the
% third dimension.
%
% INPUT
%   idx2dlin
%       Vector of linear indices referring to a 2D matrix.
%
%   sizemat
%       Either:
%           [nrows ncols]
%       or
%           [nrows ncols nlayers]
%
%   nlayers (optional)
%       Number of layers (used only if sizemat has 2 elements).
%
% OUTPUT
%   ix3dlin
%       Matrix of size:
%           [length(idx2dlin) , nlayers]
%
% EGR 2016–2026

% Ensure column vector
idx2dlin = idx2dlin(:);

% Detect dimensionality
if numel(sizemat) == 3
    nlayers = sizemat(3);
    sizemat = sizemat(1:2);
elseif numel(sizemat) == 2
    if nargin < 3
        error('nlayers must be provided when sizemat is 2D.');
    end
else
    error('sizemat must have 2 or 3 elements.');
end

% Elements per slice
nxy = prod(sizemat);

% Offsets per layer
offsets = (0:nlayers-1) * nxy;

% Expand indices
ix3dlin = idx2dlin + offsets;
