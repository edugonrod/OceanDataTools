function [vals,ixlin] = extractValues(A,vectors,points,opts)
%EXTRACTVALUES Extract values from gridded data at specified coordinates
%
%   vals = extractValues(A,vectors,points)
%
%   vals = extractValues(A,vectors,points,Name=Value)
%
%   [vals,ixlin] = extractValues(...)
%
%   Extracts values from gridded data using nearest-neighbor selection or
%   computes statistics over polygon regions.
%
%   INPUTS
%
%   A
%       Numeric data array.
%
%   vectors
%       Cell array containing coordinate vectors.
%
%   points
%       Cell array containing query coordinates.
%       Empty values [] select all values along a dimension.
%
%   OPTIONS
%
%   mode
%       "points" (default): nearest-neighbor extraction.
%       "polygon" or "polygons": statistics inside NaN-separated polygons.
%       "all": statistics over the complete domain.
%
%   stat
%       Statistic for polygon and all modes:
%       "mean" (default), "min", "max", "std", "median", "sum".
%
%   OUTPUTS
%
%   vals
%       Extracted values or computed statistics.
%
%   ixlin
%       Linear indices corresponding to extracted data locations.
%       Useful for advanced indexing and repeated extraction.
%
%   NOTES
%
%   Output dimensions are simplified by removing singleton dimensions.
%
%   Datetime and duration coordinates are supported.
%   Polygon extraction requires POLYGONSTOMASK.
%
%   EXAMPLES
%
%   vals = extractValues(A,{latvec,lonvec},{latq,lonq});
%
%   vals = extractValues(A,{latvec,lonvec},{polylat,polylon},mode="polygon");
%
%   SEE ALSO
%
%   DSEARCHN
%   POLYGONSTOMASK
%   SUB2IND4D
%   EGR + IA help

arguments
    A
    vectors
    points = []
    opts.mode (1,1) string {mustBeMember(opts.mode,["points","polygon","polygons","poly","polys","all"])} = "points"
    opts.stat (1,1) string {mustBeMember(opts.stat,["mean","min","max","std","median","sum"])} = "mean"
end

% Convert points structure to cell
if isstruct(points)
    points = {points.lats,points.lons,points.times,points.depths};
end

mode = lower(opts.mode);
stat = lower(opts.stat);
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
    case "points"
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
                if isscalar(p1) && numel(p2)>1
                    p1 = repmat(p1,size(p2));
                elseif isscalar(p2) && numel(p1)>1
                    p2 = repmat(p2,size(p1));
                end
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
            if isempty(points{d})
                if isempty(vectors{d})
                    idx{d} = 1:size(A,d);
                else
                    idx{d} = 1:numel(vectors{d});
                end
            else
                p = points{d};
                if isempty(vectors{d})
                    error('Coordinate vector for dimension %d is required when query coordinates are provided.',d)
                end
                idx{d} = dsearchn(vectors{d}(:),p(:));
            end
        end
        ixlin = sub2ind4D(size(A),idx{:});
        if isempty(points{1})
            vals = A(idx{:});
            ixlin = [];
            return
        end
        vals = reshape(A(ixlin),numel(idx{1}),[]);
    case {"polygon","polygons", "poly", "polys", "all"}
        if strcmp(mode,"all")
            mask3D = true(size(A,1),size(A,2));
            npoly = 1;
        else
            p1 = points{1};
            p2 = points{2};
            if isempty(p1) || isempty(p2)
                error('Polygon coordinates must be provided.')
            end
            [~, mask3D] = polygonsToMask({vectors{1}, vectors{2}}, {p1, p2}, maskmode = "split");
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
            if mode == "all"
                ixlin{k} = find(mask3D);
            else
                ixlin{k} = find(mask3D(:,:,k));
            end
            [iy,ix] = ind2sub([size(A,1),size(A,2)],ixlin{k});
            ix = sub2ind4D(size(A),iy,ix,idx3,idx4);
            V = A(ix);
            switch stat
                case 'mean'
                    tmp = (mean(V,1,'omitnan'));
                case 'min'
                    tmp = (min(V,[],1));
                case 'max'
                    tmp = (max(V,[],1));
                case 'std'
                    tmp = (std(V,0,1,'omitnan'));
                case 'median'
                    tmp = (median(V,1,'omitnan'));
                case 'sum'
                    tmp = (sum(V,1,'omitnan'));
            end

            if k == 1
                vals = nan(npoly,numel(tmp));
            end
            vals(k,:) = reshape(tmp,1,[]);
        end
end
