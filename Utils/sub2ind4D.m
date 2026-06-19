function ixlin = sub2ind4D(sizemat, idx1, idx2, idx3, idx4)
%SUB2IND4D Linear indices for paired points in 2D–4D arrays.
%
%   ixlin = sub2ind4D(sizemat, idx1, idx2)
%   ixlin = sub2ind4D(sizemat, idx1, idx2, idx3)
%   ixlin = sub2ind4D(sizemat, idx1, idx2, idx3, idx4)
%
% Converts paired indices in the first two dimensions into linear indices
% for 2D–4D arrays. Dimensions 3 and 4 are expanded automatically using
% implicit expansion.
%
% INPUTS
%   sizemat
%       Size of the input array:
%
%           [n1 n2]
%           [n1 n2 n3]
%           [n1 n2 n3 n4]
%
%   idx1
%       Indices along dimension 1.
%
%   idx2
%       Indices along dimension 2.
%
%       idx1 and idx2 must have the same length and are interpreted as
%       paired coordinates:
%
%           (idx1(i),idx2(i))
%
%   idx3
%       Optional indices along dimension 3.
%
%       If omitted or empty, all elements in dimension 3 are used.
%
%   idx4
%       Optional indices along dimension 4.
%
%       If omitted or empty, all elements in dimension 4 are used.
%
% OUTPUT
%   ixlin
%       Linear indices organized according to dimensionality:
%
%           2D → [npoints × 1]
%           3D → [npoints × n3]
%           4D → [npoints × n3 × n4]
%
% NOTES
%   • Dimensions 1 and 2 are always treated as paired coordinates.
%   • Dimensions 3 and 4 are expanded independently.
%   • Row or column vectors are accepted.
%   • Empty inputs [] preserve the full dimension.
%   • Uses implicit expansion (MATLAB R2016b or newer).
%
% EXAMPLES
%   % 3 stations across all depths
%   ix = sub2ind4D(size(A), iy, ix, []);
%
%   % 3 stations, selected depths, all times
%   ix = sub2ind4D(size(A), iy, ix, [1 10 20], []);
%
% EGR 202605
% egonzale@cicese.edu.mx

narginchk(3,5)

nd = numel(sizemat);

if nd < 2 || nd > 4
    error('sizemat must have 2 to 4 elements.')
end

if numel(idx1) ~= numel(idx2)
    error('idx1 and idx2 must have the same length.')
end

idx1 = idx1(:);
idx2 = idx2(:);

if nd < 3
    idx3 = 1;
elseif nargin < 4
    idx3 = 1:sizemat(3);
elseif isempty(idx3)
    idx3 = 1:sizemat(3);
end

if nd < 4
    idx4 = 1;
elseif nargin < 5
    idx4 = 1:sizemat(4);
elseif isempty(idx4)
    idx4 = 1:sizemat(4);
end
R = sizemat(1);
C = sizemat(2);
ixlin = (idx2 - 1) * R + idx1;

if nd >= 3
    idx3 = reshape(idx3(:),1,[]);
    ixlin = ixlin + (idx3 - 1) * (R * C);
end

if nd == 4
    idx4 = reshape(idx4(:),1,1,[]);
    ixlin = ixlin + (idx4 - 1) * (R * C * sizemat(3));
end