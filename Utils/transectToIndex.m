function ix3d = transectToIndex(sizemat,coords,points,mode,dim)
%TRANSECTTOINDEX Convert coordinates or a mask to grid indices.
%
%   ix3d = transectToIndex(sizemat,coords,points)
%   ix3d = transectToIndex(sizemat,coords,points,mode)
%   ix3d = transectToIndex(sizemat,coords,points,mode,dim)
%
%   SIZEMAT is the size of the data array (2 to 4 dimensions).
%   COORDS is a two-element cell array {lat,lon} containing the grid
%   coordinates. POINTS is a two columns matriz whose first element
%   contains the input coordinates or mask, depending on MODE.
%
%   MODE specifies how POINTS is interpreted:
%       "transect"  Nx2 points [lat lon] defining a polyline.
%       "lat"       [lat lon] point; finds one grid point per row.
%       "lon"       [lat lon] point; finds one grid point per column.
%       "mask"      logical 2-D mask with one true value per row or column.
%
%   DIM specifies the grid dimension along which the transect is extracted:
%       1  one index per row  (default)
%       2  one index per column
%
%   For "lat" and "lon", only the first point in POINTS{1} is used.
%   For "transect", all rows of POINTS{1} are used.
%
%   Examples:
%       ix3d = transectToIndex(size(sst),{lat,lon},{points});
%       ix3d = transectToIndex(size(sst),{lat,lon},{points},"lat");
%       ix3d = transectToIndex(size(sst),{lat,lon},{points},"lon");
%       ix3d = transectToIndex(size(sst),{lat,lon},{mask},"mask");
%
%   See also INDEX2DTO4D.
%
% EGR 2026 + IA

arguments
    sizemat (1,:) double
    coords (1,2) cell
    points (:,:) double
    mode (1,1) string = "transect"
    dim (1,1) double = 1
end

lat = coords{1};
lon = coords{2};

if numel(sizemat) < 2 || numel(sizemat) > 4
    error('sizemat must have 2 to 4 elements')
end

ny = sizemat(1);
nx = sizemat(2);

if isvector(lat) && isvector(lon)
    [lon,lat] = meshgrid(lon,lat);
end

mask = false(ny, nx);

if strcmp(mode,"lat") || strcmp(mode,"lon")
    lat0 = points{1}(1);
    lon0 = points{1}(2);
end

switch mode
    case {'lat', 'r'}
        dim = 1;
        ix = nan(ny, 1);
        for k = 1:ny
            d2 = (lat(k,:) - lat0).^2 + (lon(k,:) - lon0).^2;
            [~, ix(k)] = min(d2);
        end
        iy = (1:ny)';
        mask(sub2ind([ny, nx], iy(:), ix(:))) = true;
    case {'lon', 'c'}
        dim = 2;
        iy = nan(nx, 1);
        for k = 1:nx
            d2 = (lon(:,k) - lon0).^2 + (lat(:,k) - lat0).^2;
            [~, iy(k)] = min(d2);
        end
        ix = (1:nx)';
        mask(sub2ind([ny, nx], iy(:), ix(:))) = true;
    case {'transect','t'}
        y = points(:,1);
        x = points(:,2);
        yminall = min(y);
        ymaxall = max(y);
        if dim == 1
            ix = nan(size(lat,1),1);
            ymin = min(y(1:end-1),y(2:end));
            ymax = max(y(1:end-1),y(2:end));
            [~,imin] = min(y);
            [~,imax] = max(y);
            for k = 1:size(lat,1)
                row0 = lat(k,1);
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
                d2 = (lon(k,:) - xs).^2 + (lat(k,:) - row0).^2;
                [~,ix(k)] = min(d2);
            end
            iy = (1:size(lat,1))';
        else %dim == 2
            xminall = min(x);
            xmaxall = max(x);
            iy = nan(size(lon,2),1);
            xmin = min(x(1:end-1),x(2:end));
            xmax = max(x(1:end-1),x(2:end));
            [~,imin] = min(x);
            [~,imax] = max(x);
            for k = 1:size(lon,2)
                col0 = lon(1,k);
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
                d2 = (lat(:,k) - ys).^2 + (lon(:,k) - col0).^2;
                [~,iy(k)] = min(d2);
            end
            ix = (1:size(lon,2))';
        end
        mask(sub2ind([ny,nx],iy(:),ix(:))) = true;
    case {'mask','m'}
        if ~isequal(size(points{1}),[ny,nx])
            error('Mask size mismatch')
        end
        mask = logical(points{1});
end

if dim == 1
    if any(sum(mask,2) ~= 1)
        error('Mask must contain exactly one index per lat')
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
