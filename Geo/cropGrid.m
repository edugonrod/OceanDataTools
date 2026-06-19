function [B,vectors] = cropGrid(A,vectors,selectors)
%CROPGRID Crop N-D array using coordinate limits and index selectors
%
% Syntax
%   B = cropGrid(A,vectors,selectors)
%   [B,vectors] = cropGrid(A,vectors,selectors)
%
% Description
%   cropGrid crops an N-dimensional array using coordinate limits for
%   dimensions 1-2 and index selectors for dimensions 3+.
%
% Inputs
%   A
%       N-dimensional array.
%
%   vectors
%       Cell array containing coordinate vectors for each dimension.
%       Missing dimensions are preserved.
%
%   selectors
%       Cell array defining the crop for each dimension:
%
%       Dimensions 1-2
%           [min max] coordinate limits
%
%       Dimensions 3+
%           Index positions or ranges
%
%       [] preserves the full dimension.
%
% Outputs
%   B
%       Cropped array.
%
%   vectors
%       Cropped coordinate vectors.
%
% Examples
%
%   % 2D crop using lat/lon limits
%   [A2,vectors] = cropGrid(A,{latvec,lonvec},{latlims,lonlims})
%
%   % 3D crop keeping first 10 layers
%   [A3,vectors] = cropGrid(A,{latvec,lonvec,depth},{latlims,lonlims,1:10})
%
%   % 4D crop preserving depth and selecting time indices
%   [A4,vectors] = cropGrid(A,{latvec,lonvec,depth,timevec},...
%       {latlims,lonlims,[],100:200})
%
%   % Preserve remaining dimensions automatically
%   [A2,vectors] = cropGrid(A,{latvec,lonvec},{latlims,lonlims})
%   EGR 202605 + IA

narginchk(3,3)
nd = ndims(A);
nv = numel(vectors);
nl = numel(selectors);

if nv>nd
    error('Too many vectors.')
end

if nl>nd
    error('Too many selectors.')
end

vectors0 = vectors;
vectors(end+1:nd) = {[]};
selectors(end+1:nd) = {[]};
idx = cell(1,nd);
for d = 1:nd
    if isempty(vectors{d})
        idx{d} = 1:size(A,d);
        continue
    end

    if isempty(selectors{d})
        idx{d} = 1:numel(vectors{d});
        continue
    end

    vec = vectors{d};
    lim = selectors{d};
    if isdatetime(vec)
        vec = datenum(vec);
    end

    if isduration(vec)
        vec = seconds(vec);
    end

    if isdatetime(lim)
        lim = datenum(lim);
    end

    if isduration(lim)
        lim = seconds(lim);
    end

    if d<=2
        ix = sort(dsearchn(vec(:),lim(:)));
        idx{d} = ix(1):ix(end);
    else
        idx{d} = lim;
    end
end

B = A(idx{:});
vectors = vectors0;
for d = 1:nv
    if isempty(vectors{d})
        continue
    end
    vectors{d} = vectors{d}(idx{d});
end

