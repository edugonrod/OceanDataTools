function B = scatterInterp(A, oldcoords, newcoords, varargin)
%SCATTERINTERP Interpolate scattered data in 1D–4D.
%
%   B = scatterInterp(A, oldcoords, newcoords)
%   B = scatterInterp(A, oldcoords, newcoords, method)
%   B = scatterInterp(A, oldcoords, newcoords, method, Name,Value)
%
% Interpolates scattered data using dimension-dependent interpolation
% methods. Supports 1D–4D scattered interpolation and returns outputs with
% dimensions defined by the query vectors.
%
% INPUTS
%   A
%       Input scattered data:
%
%           1D: vector
%           2D: scattered observations
%           3D: scattered observations
%           4D: scattered observations evolving in time
%
%       For 4D interpolation, A must be organized as:
%
%           [npoints × ntime]
%
%   oldcoords
%       Cell array containing the original coordinate vectors.
%
%       Coordinates must follow the same order as the dimensions of A:
%
%           {dim1}
%           {dim1,dim2}
%           {dim1,dim2,dim3}
%           {dim1,dim2,dim3,dim4}
%
%       Examples:
%
%           A(y,x)
%               oldcoords = {y,x}
%
%           A(lat,lon,depth)
%               oldcoords = {lat,lon,depth}
%
%           A(lat,lon,depth,time)
%               oldcoords = {lat,lon,depth,time}
%
%       Coordinate vectors must have the same length as
%       the number of scattered observations.
%
%       In 1D, vectors may also be provided directly
%       instead of a cell array.
%
%   newcoords
%       Cell array containing the query vectors.
%
%       Coordinates must follow the same order as
%       oldcoords and the dimensions of A:
%
%       This order is preserved in the output.
%
%           {dim1q}
%           {dim1q,dim2q}
%           {dim1q,dim2q,dim3q}
%           {dim1q,dim2q,dim3q,dim4q}
%
%       Output size follows the order of query vectors:
%
%           1 vector  → vector
%           2 vectors → matrix
%           3 vectors → 3D tensor
%           4 vectors → 4D tensor
%
%   method
%       Interpolation method.
%
%       1D methods:
%
%           'nearest'
%           'linear'  (default)
%           'cubic'
%           'makima'
%           'spline'
%           'pchip'
%
%       2D–3D methods:
%
%           'nearest'
%           'linear'  (default)
%           'natural'
%
%       In 4D, spatial interpolation is performed independently at each
%       time step and followed by temporal interpolation.
%
% NAME–VALUE OPTIONS
%   'Extrap'
%       Extrapolation value or method. Default is no extrapolation
%       (returns NaN outside the domain).
%
%   'NaNMethod'
%       Method to handle NaNs:
%
%           'preserve'  preserve NaNs (default)
%           'ignore'    ignore NaNs during interpolation
%
% NOTES
%   • 1D interpolation accepts unsorted coordinates.
%   • Duplicate coordinates in 1D are automatically removed.
%   • 2D–3D interpolation uses SCATTEREDINTERPOLANT
%     or a custom interpolation function.
%   • 4D interpolation is not a true 4D scattered interpolation.
%   • In 4D, interpolation is performed independently in space and then in time.
%   • Time vectors in 4D must be monotonic.
%   • Supports numeric, datetime and duration time vectors.
%
% EGR 202605 + IA
% egonzale@cicese.edu.mx

narginchk(3,inf)

if ~iscell(oldcoords)
    oldcoords = {oldcoords};
end

if ~iscell(newcoords)
    newcoords = {newcoords};
end

method = 'linear';

if ~isempty(varargin) && ...
        (ischar(varargin{1}) || isstring(varargin{1}) || isa(varargin{1},'function_handle'))
    method = varargin{1};
    varargin(1) = [];
end

p = inputParser;
p.addParameter('Extrap',[]);
p.addParameter('NaNMethod','preserve');
p.parse(varargin{:});
opt = p.Results;
nd = numel(oldcoords);

if numel(newcoords) ~= nd
    error('Number of coordinate vectors must match.')
end

if nd < 1 || nd > 4
    error('scatterInterp supports 1D to 4D only.')
end

if nd == 1
    x = oldcoords{1};
    xq = newcoords{1};
    if numel(x) ~= numel(A)
        error('Coordinate vector length must match data size.')
    end

    if isdatetime(x)
        x = datenum(x);
    elseif isduration(x)
        x = seconds(x);
    end

    if isdatetime(xq)
        xq = datenum(xq);
    elseif isduration(xq)
        xq = seconds(xq);
    end

    [x, ixsort] = sort(x);
    A = A(ixsort);
    ixdup = [false; diff(x(:)) == 0];
    if any(ixdup)
        x(ixdup) = [];
        A(ixdup) = [];
    end

    ix = isfinite(A);
    if strcmpi(opt.NaNMethod,'ignore')
        x = x(ix);
        A = A(ix);
    end

    if isempty(opt.Extrap)
        B = interp1(x,A,xq,method,nan);
    else
        B = interp1(x,A,xq,method,opt.Extrap);
    end
    return
end

if nd <= 3
    v = A(:);
    X = oldcoords;
    if nd == 2
        [Xq{1}, Xq{2}] = ndgrid(newcoords{1}, newcoords{2});
    elseif nd == 3
        [Xq{1}, Xq{2}, Xq{3}] = ndgrid(newcoords{1}, newcoords{2}, newcoords{3});
    end
    for d = 1:nd
        if numel(X{d}) ~= numel(v)
            error('Coordinate vector %d length must match data size.',d)
        end
    end
    ix = isfinite(v);
    if strcmpi(opt.NaNMethod,'ignore')
        for d = 1:nd
            X{d} = X{d}(ix);
        end
        v = v(ix);
    end
    if isa(method,'function_handle')
        if nd == 2
            B = method(X{1}, X{2}, v, newcoords{1}, newcoords{2});
        else
            error('Custom interpolation methods currently support 2D only.')
        end
        return
    end
    if isempty(opt.Extrap)
        extrap = 'none';
    else
        extrap = opt.Extrap;
    end

    if nd == 2
        F = scatteredInterpolant(X{1}, X{2}, v, method, extrap);
        B = F(Xq{1}, Xq{2});
    else
        F = scatteredInterpolant(X{1}, X{2}, X{3}, v, method, extrap);
        B = F(Xq{1}, Xq{2}, Xq{3});
    end
    return
end

x = oldcoords{1};
y = oldcoords{2};
z = oldcoords{3};
t = oldcoords{4};

xq = newcoords{1};
yq = newcoords{2};
zq = newcoords{3};
tq = newcoords{4};

if size(A,2) ~= numel(t)
    error('Time dimension size must match time vector length.')
end

dt = diff(t(:));

if any(dt == 0) || ~(all(dt > 0) || all(dt < 0))
    error('Time vector must be monotonic.')
end

tix = 1:numel(t);
if isequal(t, tq)
    tqix = tix;
else
    tqix = interp1(t, tix, tq, 'linear', nan);
end

[Xq, Yq, Zq] = ndgrid(xq, yq, zq);
nq = numel(Xq);
nt = numel(t);
Btmp = nan(nq, nt);
for k = 1:nt
    vk = A(:,k);
    ix = isfinite(vk);
    if strcmpi(opt.NaNMethod,'ignore')
        xk = x(ix);
        yk = y(ix);
        zk = z(ix);
        vk = vk(ix);
    else
        xk = x;
        yk = y;
        zk = z;
    end

    if isempty(opt.Extrap)
        extrap = 'none';
    else
        extrap = opt.Extrap;
    end

    F = scatteredInterpolant(xk, yk, zk, vk, method, extrap);
    Vq = F(Xq, Yq, Zq); Btmp(:,k) = Vq(:);
end

if isequal(tix, tqix)
    B = Btmp;
else
    if isempty(opt.Extrap)
        B = interp1(tix, Btmp', tqix, 'linear', nan)';
    else
        B = interp1(tix, Btmp', tqix, 'linear', opt.Extrap)';
    end
end
B = reshape(B, numel(xq), numel(yq), numel(zq), numel(tq));
