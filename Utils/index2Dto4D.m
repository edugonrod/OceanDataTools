function ix4dlin = index2Dto4D(idx2dlin,sizemat,idx3,idx4)
% INDEX2DTO4D Expand 2D linear indices into 3D or 4D indices.
%
%   ix4dlin = index2Dto4D(idx2dlin,sizemat)
%   ix4dlin = index2Dto4D(idx2dlin,sizemat,idx3)
%   ix4dlin = index2Dto4D(idx2dlin,sizemat,idx3,idx4)
%
% Converts linear indices referring to a 2D grid into
% corresponding linear indices of a 3D or 4D array.
%
% INPUT
%   idx2dlin
%       Vector of linear indices referring to the
%       spatial dimensions [ny nx].
%
%   sizemat
%       Array size:
%
%           [ny nx]
%           [ny nx nz]
%           [ny nx nz nt]
%
%   idx3
%       Indices of the third dimension.
%
%       [] = all layers (default)
%
%   idx4
%       Indices of the fourth dimension.
%
%       [] = all layers (default)
%
% OUTPUT
%   ix4dlin
%       Linear indices expanded to selected
%       dimensions.
%
% EGR 2016–2026

idx2dlin = idx2dlin(:);
nd = numel(sizemat);
if nd < 2 || nd > 4
    error('sizemat must have 2 to 4 elements.')
end

if nargin < 3 || isempty(idx3)
    if nd >= 3
        idx3 = 1:sizemat(3);
    else
        idx3 = 1;
    end
end

if nargin < 4 || isempty(idx4)
    if nd == 4
        idx4 = 1:sizemat(4);
    else
        idx4 = 1;
    end
end

[iy,ix] = ind2sub(sizemat(1:2),idx2dlin);
ix4dlin = sub2ind4D(sizemat,iy,ix,idx3,idx4);

