function shpcrop = cropShapefile(shpfile,limits,opts)
%CROPSHAPEFILE Crop shapefile polygons to a geographic region.
%
% Syntax
%   shpcrop = cropShapefile(shpfile,{lats,lons})
%   shpcrop = cropShapefile(shpfile,{lats,lons},mode="box")
%   shpcrop = cropShapefile(shpfile,{lats,lons},mode="polygon")
%
% Description
%   cropShapefile extracts the portion of a shapefile contained within
%   the geographic region defined by latitude and longitude coordinates.
%
% Inputs
%   shpfile
%       Structure obtained from SHAPEREAD containing polygon geometry.
%   limits
%       Cell array containing latitude and longitude coordinates:
%       {lats,lons}
%   mode
%       Cropping mode:
%       "box"      limits are [min max] latitude and longitude.
%       "polygon"  limits are the latitude and longitude vertices of a
%                  polygon.
%
% Outputs
%   shpcrop
%       Structure containing cropped polygons compatible with MAPSHOW.
%
% EGR + IA help
% 20251020

arguments
    shpfile
    limits (1,2) cell
    opts.mode (1,1) string {mustBeMember(opts.mode,["box","polygon"])} = "box"
end

if ischar(shpfile) || isstring(shpfile)
    shpfile = shaperead(shpfile);
end

lats = limits{1};
lons = limits{2};
if numel(lats) ~= numel(lons)
    error('cropShapefile:InvalidLimits','Latitude and longitude vectors must have the same number of elements.')
end
latlims = [min(lats) max(lats)];
lonlims = [min(lons) max(lons)];
if opts.mode == "box"
    clipX = lonlims([1 2 2 1 1]);
    clipY = latlims([1 1 2 2 1]);
else
    clipX = lons(:)';
    clipY = lats(:)';
    clipX(end+1) = clipX(1);
    clipY(end+1) = clipY(1);
end

if strcmpi(shpfile(1).Geometry,"Polygon")
    clipPoly = polyshape(clipX,clipY);
    shpcrop = struct('Geometry',{},'X',{},'Y',{},'BoundingBox',{});
    n = 0;
    for k = 1:numel(shpfile)
        p = polyshape(shpfile(k).X,shpfile(k).Y);
        p = intersect(p,clipPoly);
        if isempty(p.Vertices)
            continue
        end
        [x,y] = boundary(p);
        n = n+1;
        shpcrop(n).Geometry = 'Polygon';
        shpcrop(n).X = x;
        shpcrop(n).Y = y;
        shpcrop(n).BoundingBox = [min(x,[],'omitnan') min(y,[],'omitnan');max(x,[],'omitnan') max(y,[],'omitnan')];
    end
    return
end

warningState = warning('off','all');
shpcrop = shpfile([]);
for k = 1:numel(shpfile)
    shpbox = shpfile(k).BoundingBox;
    if shpbox(2,1) < lonlims(1) || shpbox(1,1) > lonlims(2) || shpbox(2,2) < latlims(1) || shpbox(1,2) > latlims(2)
        continue
    end
    X = shpfile(k).X;
    Y = shpfile(k).Y;
    xout = [];
    yout = [];
    ind = [0 find(isnan(X) | isnan(Y)) numel(X)+1];
    for j = 1:numel(ind)-1
        x = X(ind(j)+1:ind(j+1)-1);
        y = Y(ind(j)+1:ind(j+1)-1);
        for i = 1:numel(x)-1
            x1 = x(i);
            x2 = x(i+1);
            y1 = y(i);
            y2 = y(i+1);
            [xi,yi] = polyxpoly([x1(:);x2(:)],[y1(:);y2(:)],clipX(:),clipY(:));
            t = ((xi-x1)*(x2-x1)+(yi-y1)*(y2-y1))/((x2-x1)^2+(y2-y1)^2);
            tx = [0;t;1];
            tx = sort(tx);
            tx = tx([true;diff(tx)>eps]);
            xx = x1+tx*(x2-x1);
            yy = y1+tx*(y2-y1);
            inside = inpolygon((xx(1:end-1)+xx(2:end))/2,(yy(1:end-1)+yy(2:end))/2,clipX,clipY);
            for m = find(inside(:))'
                xout = [xout;xx(m);xx(m+1);NaN];
                yout = [yout;yy(m);yy(m+1);NaN];
            end
        end
    end
    if isempty(xout)
        continue
    end
    shp = shpfile(k);
    shp.X = xout';
    shp.Y = yout';
    valid = ~isnan(xout);
    shp.BoundingBox = [min(xout(valid)) min(yout(valid));max(xout(valid)) max(yout(valid))];
    shpcrop(end+1) = shp;
end
warning(warningState);
