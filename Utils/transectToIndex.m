function ix3d = transectToIndex(sizemat, row, col, mode, transect, dim)
% TRANSECTTOINDEX Extract linear indices along a transect from a structured grid.
%
%   ix3d = transectToIndex(sizemat, row, col, mode, transect, dim)
%   ix3d = transectToIndex(...)
%
% Returns linear indices along a transect defined over a structured 2D or
% 3D grid. Supports rectilinear and curvilinear coordinate systems.
%
% This function is particularly useful for extracting sections used in
% Hovmöller diagrams and other space–time analyses along fixed rows,
% columns or arbitrary transects.
%
% INPUT
%   sizemat
%       Grid size:
%           [ny, nx]
%       or
%           [ny, nx, nz]
%       or
%           [ny, nx, nz, nt]
%
%   row, col
%       Grid coordinates. Either vectors:
%           row(ny), col(nx)
%       or matrices:
%           row(ny,nx), col(ny,nx)
%
%   mode
%       Transect definition method:
%
%           'row'
%               Constant-row transect passing near [row0, col0]
%
%           'col'
%               Constant-column transect passing near [row0, col0]
%
%          'transect'
%               Polyline defined by:
%                   [row, col] (Nx2)
%
%           'mask'
%               Logical mask (ny-by-nx) containing one true value per row or
%               column depending on dim
%
%           'index'
%               Vector of 2D linear indices
%
%   transect
%       Depends on mode:
%
%           'row','col'
%               [row0 col0]
%
%           'transect'
%               Nx2 array of coordinates
%
%           'mask'
%               logical(ny,nx)
%
%           'index'
%               vector of linear indices
%
%   dim
%       Sampling direction:
%
%           1   one index per row
%           2   one index per column
%
%       Required for:
%           'transect','mask'
%
% OUTPUT
%   ix3d
%   Linear indices expanded to match the
%   third and fourth dimensions when present.
%
%   Size examples:
%
%   [npoints]
%   [npoints, nz]
%   [npoints, nz, nt]
%
% NOTES
%   Indices are ordered along the selected sampling direction (dim).
%
%   Distance selection uses nearest-neighbor search in coordinate space,
%   allowing application to rectilinear and curvilinear grids.
%
%   For 'transect', if multiple intersections occur along a row or column,
%   the first intersection following the transect definition order is used.
%
% EXAMPLE
%   Extract indices along an oblique transect defined by two coordinates:
%
%       x = [-114.86; -105.47]; y = [31.521; 20.552];
%       transect = [y, x];
%
%       ix3d = transectToIndex(size(PP), latvec, lonvec, 'transect', transect, 1);
%
%   Then extract the section:
%
%       section = PP(ix3d);
%
%   Useful for constructing Hovmöller diagrams along an oblique transect.
%
% EGR 2026 + IA

if numel(sizemat) < 2 || numel(sizemat) > 4
    error('sizemat must have 2 to 4 elements')
end

ny = sizemat(1);
nx = sizemat(2);

if strcmp(mode, 'index')
    ix3d = index2Dto4D(transect(:), sizemat);
    return
end

if isvector(row) && isvector(col)
    [col,row] = meshgrid(col,row);
end
mask = false(ny, nx);

if strcmp(mode,'row') || strcmp(mode,'col')
    row0 = transect(1);
    col0 = transect(2);
end
switch mode
    case {'row', 'r'}
        dim = 1;
        ix = nan(ny, 1);
        for k = 1:ny
            d2 = (row(k, :) - row0).^2 + (col(k, :) - col0).^2;
            [~, ix(k)] = min(d2);
        end
        iy = (1:ny)';
        mask(sub2ind([ny, nx], iy(:), ix(:))) = true;
    case {'col', 'c'}
        dim = 2;
        iy = nan(nx, 1);
        for k = 1:nx
            d2 = (col(:, k) - col0).^2 + (row(:, k) - row0).^2;
            [~, iy(k)] = min(d2);
        end
        ix = (1:nx)';
        mask(sub2ind([ny, nx], iy(:), ix(:))) = true;
    case {'transect','t'}
        y = transect(:,1);
        x = transect(:,2);
        yminall = min(y);
        ymaxall = max(y);
        if dim == 1
            ix = nan(size(row,1),1);
            ymin = min(y(1:end-1),y(2:end));
            ymax = max(y(1:end-1),y(2:end));
            [~,imin] = min(y);
            [~,imax] = max(y);
            for k = 1:size(row,1)
                row0 = row(k,1);                
                if row0 < yminall
                    j = max(imin-1,1);
                elseif row0 > ymaxall
                    j = min(imax,numel(y)-1);
                else
                    for j = 1:numel(x)-1
                        if row0 >= ymin(j) && row0 <= ymax(j)
                            break
                        end
                    end
                end
                t = (row0 - y(j)) / (y(j+1) - y(j));
                xs = x(j) + t * (x(j+1) - x(j));
                d2 = (col(k,:) - xs).^2 + (row(k,:) - row0).^2;
                [~,ix(k)] = min(d2);
            end
            iy = (1:size(row,1))';
        else %dim == 2
            xminall = min(x);
            xmaxall = max(x);
            iy = nan(size(col,2),1);
            xmin = min(x(1:end-1),x(2:end));
            xmax = max(x(1:end-1),x(2:end));
            [~,imin] = min(x);
            [~,imax] = max(x);
            for k = 1:size(col,2)
                col0 = col(1,k);               
                if col0 < xminall
                    j = max(imin-1,1);
                elseif col0 > xmaxall
                    j = min(imax,numel(x)-1);
                else
                    for j = 1:numel(x)-1
                        if col0 >= xmin(j) && col0 <= xmax(j)
                            break
                        end
                    end
                end
                t = (col0 - x(j)) / (x(j+1) - x(j));
                ys = y(j) + t * (y(j+1) - y(j));
                d2 = (row(:,k) - ys).^2 + (col(:,k) - col0).^2;
                [~,iy(k)] = min(d2);
            end
            ix = (1:size(col,2))';
        end
        mask(sub2ind([ny,nx],iy(:),ix(:))) = true;
    case {'mask', 'm'}
        if ~isequal(size(transect), [ny, nx])
            error('Mask size mismatch')
        end
        mask = logical(transect);
    otherwise
        error('Invalid mode')
end

if dim == 1
    if any(sum(mask,2) ~= 1)
        error('Mask must contain exactly one index per row')
    end
else
    if any(sum(mask,1) ~= 1)
        error('Mask must contain exactly one index per column')
    end
end

[iy,ix] = find(mask);
if dim == 1
    [iy,k] = sort(iy);
    ix = ix(k);
else
    [ix,k] = sort(ix);
    iy = iy(k);
end

ix3d = index2Dto4D(sub2ind([ny,nx],iy(:),ix(:)),sizemat);
