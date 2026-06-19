function [vals, ixlin] = extractValues(A, vectors, points, mode, stat)
% extractValues Extract values or regional statistics from arrays.
%
%   [vals, ixlin] = extractValues(A, vectors, points)
%
%   [vals, ixlin] = extractValues(A, vectors, points,...
%       mode, stat)
%
%   Extracts values or computes regional statistics from
%   1-D, 2-D, 3-D, or 4-D arrays using real-world coordinates
%   instead of explicit indices.
%
%   Coordinates are supplied through cell arrays defining
%   dimension vectors and query locations:
%
%       vectors = {dim1vec, dim2vec, dim3vec, dim4vec}
%       points  = {dim1pts, dim2pts, dim3pts, dim4pts}
%
%   Dimensions must follow the actual organization of A.
%
%   Examples:
%
%       2-D:
%       A(lat,lon)
%
%       3-D:
%       A(lat,lon,depth)
%
%       4-D:
%       A(lat,lon,depth,time)
%
% INPUTS
%   A
%       Input array. Can be 1-D, 2-D, 3-D, or 4-D.
%
%   vectors
%       Cell array containing coordinate vectors associated
%       with each array dimension:
%
%           {dim1vec, dim2vec, dim3vec, dim4vec}
%
%       Examples:
%
%           {latvec, lonvec}
%           {latvec, lonvec, depth}
%           {latvec, lonvec, depth, timevec}
%
%       Datetime and duration vectors are supported.
%
%   points
%       Cell array containing query coordinates:
%
%           {dim1pts, dim2pts, dim3pts, dim4pts}
%
%       Empty values [] indicate all elements along that
%       dimension.
%
%       Dimensions 1 and 2 are treated as paired coordinates
%       and must have equal length.
%
%       Examples:
%
%           % Single point
%           {24.5, -110.3}
%
%           % Multiple paired stations
%           {latq, lonq}
%
%           % Specific depths
%           {[], [], [10 50 100]}
%
%           % Single time
%           {[], [], [], datetime(2024,1,1)}
%
%   mode
%       Extraction mode:
%
%           'points'
%               Extract nearest-neighbor point values
%               (default).
%
%           'polygon'
%               Compute regional statistics inside one or
%               more polygons separated by NaNs.
%
%           'all'
%               Compute statistics over the full spatial
%               domain.
%
%               Equivalent to applying a single polygon
%               covering the entire domain.
%
%   stat
%       Statistic to compute
%
%           'mean'    (default)
%           'min'
%           'max'
%           'std'
%           'median'
%           'sum'
%
%       Ignored when MODE = 'points'.
%
% OUTPUTS
%   vals
%       Extracted values or computed statistics.
%
%       Output size depends on MODE and selected
%       dimensions.
%
%       Examples:
%
%           'points'
%
%               nPoints × depth × time
%
%           'polygon'
%
%               nPolygons × depth × time
%
%           'all'
%
%               1 × depth × time
%
%           Spatial slice
%
%               lat × lon
%
%   ixlin
%       Linear indices used during extraction.
%
%           'points'
%               Vector or array of linear indices.
%
%           'polygon'
%               Cell array containing polygon pixel
%               indices.
%
%           'all'
%               Cell array containing indices of the
%               full spatial domain.
%
% NOTES
%   • Extraction uses nearest-neighbor selection
%     (no interpolation).
%
%   • Dimensions 1 and 2 are treated as paired
%     coordinates.
%
%   • Multiple polygons are supported and must
%     be separated by NaN values.
%
%   • Empty coordinates [] select all values
%     along a dimension.
%
%   • Datetime and duration vectors are supported.
%
%   • Requires SUB2IND4D and POLYGONSTOMASK.
%
% EXAMPLES
%   % Point extraction from a 2-D field
%   vals = extractValues(sst,...
%       {latvec, lonvec},...
%       {24.5, -110.3});
%
%   % Multiple stations from a 4-D field
%   vals = extractValues(chl,...
%       {latvec, lonvec, depth, timevec},...
%       {latq, lonq, [10 50 100], []});
%
%   % Polygon statistics
%   vals = extractValues(chl,...
%       {latvec, lonvec, depth, timevec},...
%       {polylat, polylon, 1:3, []},...
%       'polygon');
%
%   % Statistics over the full domain
%   vals = extractValues(chl,...
%       {latvec, lonvec, depth, timevec},...
%       {[], [], 1:3, []},...
%       'all');
%
%   % Single spatial slice
%   vals = extractValues(chl,...
%       {latvec, lonvec, depth, timevec},...
%       {[], [], 1, timevec(1)});
%
% SEE ALSO
%   DSEARCHN, POLYGONSTOMASK, SUB2IND4D
%
% EGR 20160603 | unified & extended 2026

narginchk(3,5)

if nargin < 4 || isempty(mode)
    mode = 'points';
end

if nargin < 5 || isempty(stat)
    stat = 'mean';
end

mode = lower(mode);
stat = lower(stat);
nd = ndims(A);

if numel(vectors) > nd
    error('Too many vectors for ndims(A).')
end

if numel(vectors) < nd
    vectors(end+1:nd) = {[]};
end

if numel(points) > nd
    error('Too many point dimensions for ndims(A).')
end

if numel(points) < nd
    points(end+1:nd) = {[]};
end

for d = 1:nd
    if isdatetime(vectors{d})
        vectors{d} = datenum(vectors{d});
    elseif isduration(vectors{d})
        vectors{d} = seconds(vectors{d});
    end

    if ~isempty(points{d})
        if isdatetime(points{d})
            points{d} = datenum(points{d});
        elseif isduration(points{d})
            points{d} = seconds(points{d});
        end
    end
end

switch mode
    case 'points'
        idx = cell(1,nd);
        if nd >= 2
            if isempty(points{1}) ~= isempty(points{2})
                error('Dimensions 1 and 2 must both be empty or both defined.')
            end
            if isempty(points{1})
                idx{1} = 1:numel(vectors{1});
                idx{2} = 1:numel(vectors{2});
            else
                p1 = points{1};
                p2 = points{2};
                if numel(p1) ~= numel(p2)
                    error('Dimensions 1 and 2 must have the same length.')
                end
                idx{1} = dsearchn(vectors{1}(:),p1(:));
                idx{2} = dsearchn(vectors{2}(:),p2(:));
            end
        else

            if isempty(points{1})
                idx{1} = 1:numel(vectors{1});
            else
                p1 = points{1};
                idx{1} = dsearchn(vectors{1}(:),p1(:));
            end
        end

        for d = 3:nd
            if isempty(vectors{d})
                idx{d} = 1:size(A,d);
            elseif isempty(points{d})
                idx{d} = 1:numel(vectors{d});
            else
                p = points{d};
                idx{d} = dsearchn(vectors{d}(:), p(:));
            end
        end
        ixlin = sub2ind4D(size(A),idx{:});
        if isempty(points{1})
            vals = A(idx{:});
            ixlin = [];
            return
        end
        vals = reshape(A(ixlin),size(ixlin));
    case {'polygon','polygons', 'all'}
        if strcmp(mode,'all')
            mask3D = true(size(A,1),size(A,2));
            npoly = 1;
        else
            p1 = points{1};
            p2 = points{2};
            if isempty(p1) || isempty(p2)
                error('Polygon coordinates must be provided.')
            end
            [~, mask3D] = polygonsToMask(p2, p1, vectors{2}, vectors{1}, 0, 'zeros', 'split');
            npoly = size(mask3D,3);
        end
        idx3 = [];
        idx4 = [];
        if nd >= 3 && ~isempty(points{3})
            p = points{3};
            idx3 = dsearchn(vectors{3}(:),p(:));
        end

        if nd == 4 && ~isempty(points{4})
            p = points{4};
            idx4 = dsearchn(vectors{4}(:),p(:));
        end

        ixlin = cell(npoly,1);
        for k = 1:npoly
            if strcmp(mode,'all')
                ixlin{k} = find(mask3D);
            else
                ixlin{k} = find(mask3D(:,:,k));
            end
            [iy,ix] = ind2sub([size(A,1),size(A,2)],ixlin{k});
            ix = sub2ind4D(size(A),iy,ix,idx3,idx4);
            V = A(ix);
            switch stat
                case 'mean'
                    tmp = squeeze(mean(V,1,'omitnan'));
                case 'min'
                    tmp = squeeze(min(V,[],1));
                case 'max'
                    tmp = squeeze(max(V,[],1));
                case 'std'
                    tmp = squeeze(std(V,0,1,'omitnan'));
                case 'median'
                    tmp = squeeze(median(V,1,'omitnan'));
                case 'sum'
                    tmp = squeeze(sum(V,1,'omitnan'));
            end

            if k == 1
                vals = nan([npoly, size(tmp)]);
            end
            vals(k,:,:) = tmp;
        end
    otherwise
        error('Invalid mode.')
end
vals = squeeze(vals);
