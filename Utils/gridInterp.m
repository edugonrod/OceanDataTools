function B = gridInterp(A, oldvecs, newvecs, varargin)
%GRIDINTERP Resample regular gridded data in 1D–4D.
%
%   B = gridInterp(A, oldvecs, newvecs)
%   B = gridInterp(A, oldvecs, newvecs, method)
%   B = gridInterp(A, oldvecs, newvecs, method, Name,Value)
%
% Resamples regularly gridded data using sequential interpolation
% along selected dimensions.
%
% Supports 1D–4D arrays and partial interpolation by dimension.
%
% INPUT
%
%   A
%       Input array.
%
%       Supported dimensions:
%
%           1D: dim1
%           2D: dim1 × dim2
%           3D: dim1 × dim2 × dim3
%           4D: dim1 × dim2 × dim3 × dim4
%
%   oldvecs
%       Cell array containing the original coordinate vectors.
%
%       Coordinates must follow the same order as
%       the dimensions of A:
%
%           {dim1}
%           {dim1,dim2}
%           {dim1,dim2,dim3}
%           {dim1,dim2,dim3,dim4}
%
%       Examples:
%
%           A(y, x)
%               oldvecs = {y, x}
%
%           A(lat, lon, depth)
%               oldvecs = {lat, lon, depth}
%
%           A(lat, lon, depth, time)
%               oldvecs = {lat, lon, depth, time}
%
%       In 1D, vectors may also be provided directly
%       instead of a cell array.
%
%   newvecs
%       Cell array containing the new coordinate vectors.
%
%       Coordinates must follow the same order as
%       oldvecs and the dimensions of A.
%
%       This order is preserved in the output.
%
%           {dim1q}
%           {dim1q,dim2q}
%           {dim1q,dim2q,dim3q}
%           {dim1q,dim2q,dim3q,dim4q}
%
%       Empty elements [] preserve the original dimension:
%
%           {[],[],depth2,[]}
%
%       interpolates only along the third dimension.
%
%   method
%       Interpolation method.
%
%       Default:
%
%           'linear'
%
%       Supported methods:
%
%           'nearest'
%           'linear'
%           'cubic'
%           'makima'
%           'spline'
%           'pchip'
%
% NAME–VALUE OPTIONS
%
%   'Extrap'
%       Extrapolation value or method.
%
%       Default:
%
%           no extrapolation
%
%       returning NaN outside the domain.
%
%   'NaNMethod'
%       Method to handle NaNs:
%
%           'preserve'  preserve NaNs (default)
%           'ignore'    ignore NaNs during interpolation
%
% NOTES
%
%   • Coordinate vectors must be monotonic.
%
%   • Increasing or decreasing vectors are supported.
%
%   • Datetime and duration vectors are supported.
%
%   • Empty dimensions [] may be used to skip interpolation
%     along selected dimensions.
%
%   • Interpolation is performed sequentially
%     by dimension.
%
% EXAMPLE
%
%   temp2 = gridInterp(temp, ...
%       {lat, lon, depth, time}, ...
%       {lat2, lon2, [], []});
%
%   interpolates only latitude and longitude.
%
% SEE ALSO
%
%   INTERP1
%   INTERPN
%   SCATTERINTERP
%
% EGR 202605 + IA
% egonzale@cicese.edu.mx

narginchk(3,inf)

if ~iscell(oldvecs)
    oldvecs = {oldvecs};
end

if ~iscell(newvecs)
    newvecs = {newvecs};
end

method = 'linear';

if ~isempty(varargin) && (ischar(varargin{1}) || isstring(varargin{1}) ...
        || isa(varargin{1},'function_handle'))
    method = varargin{1};
    varargin(1) = [];
end

p = inputParser;
p.addParameter('Extrap',[]);
p.addParameter('NaNMethod','preserve');
p.parse(varargin{:});
opt = p.Results;

sz = size(A);
if isvector(A)
    nd = 1;
    sz = numel(A);
else
    nd = ndims(A);
end

if numel(oldvecs) > nd
    error('Too many old vectors.')
end

if numel(oldvecs) < nd
    oldvecs(end+1:nd) = {[]};
end

if numel(newvecs) > nd
    error('Too many new vectors.')
end

if numel(newvecs) < nd
    newvecs(end+1:nd) = {[]};
end

B = A;
for d = 1:nd
    oldv = oldvecs{d};
    newv = newvecs{d};
    if isempty(newv)
        continue
    end

    if isempty(oldv)
        error('Old vector in dimension %d cannot be empty.',d)
    end
    if numel(oldv) ~= sz(d)
    error('Dimension %d: vector length (%d) does not match array size (%d).',...
        d,numel(oldv),sz(d))
    end

    if isdatetime(oldv)
        oldv = datenum(oldv);
    elseif isduration(oldv)
        oldv = days(oldv);
    end

    if isdatetime(newv)
        newv = datenum(newv);
    elseif isduration(newv)
        newv = days(newv);
    end

    dx = diff(oldv);
    if any(dx==0) || ~(all(dx>0) || all(dx<0))
        error('Input vectors must be monotonic.')
    end

    flipin = all(dx<0);
    if flipin
        oldv = flip(oldv);
        B = flip(B,d);
    end

    if nd == 1
        B = B(:);
    else
        perm = [d, setdiff(1:nd,d)];
        B = permute(B,perm);
        szOrig = size(B);
        B = reshape(B,size(B,1),[]);
    end
    
    szB = size(B);
    if strcmpi(opt.NaNMethod,'ignore')
        Bout = nan(numel(newv),size(B,2));
        for k = 1:size(B,2)
            y = B(:,k);
            ix = isfinite(y);
            if nnz(ix) < 2
                continue
            end

            if isempty(opt.Extrap)
                Bout(:,k) = interp1(oldv(ix),y(ix),newv,method,nan);
            else
                Bout(:,k) = interp1(oldv(ix),y(ix),newv,method,opt.Extrap);
            end
        end
    else

        if isempty(opt.Extrap)
            Bout = interp1(oldv,B,newv,method,nan);
        else
            Bout = interp1(oldv,B,newv,method,opt.Extrap);
        end
    end

    szOrig(1) = numel(newv);
    B = reshape(Bout,szOrig);
    if nd > 1
        B = ipermute(B,perm);
    end

    if flipin && issorted(newv,'descend')
        B = flip(B,d);
    end
end
