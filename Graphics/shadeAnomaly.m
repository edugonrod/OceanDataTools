function [hlin, htop, hbot] = shadeAnomaly(x, y, varargin)
%shadeAnomaly  Plots anomalies as shaded regions above/below a threshold.
%
%   shadeAnomaly(x, y) plots a line with red fill above zero and blue fill below zero.
%
%   shadeAnomaly(..., 'thresh', T) specifies the threshold(s). T can be a scalar
%   or a two-element vector [low high]. Defaults to 0.
%
%   shadeAnomaly(..., 'topcolor', C1, 'bottomcolor', C2) sets the fill colors for
%   values above and below the threshold. Colors can be RGB triplets or short names.
%
%   [hlin, htop, hbot] = shadeAnomaly(...) returns handles to the line and shaded patches.
%
%   This function works with numeric or datetime x-values.
%
%   Example:
%       t = datetime(2023,1,1) + calmonths(0:11);
%       y = sin(2*pi*(0:11)/12) + 0.1*randn(1,12);
%       shadeAnomaly(t, y, 'thresh', 0, 'topcolor', [1 0 0], 'bottomcolor', [0 0 1]);

% Author: Adapted and simplified by egonzale@cicese.edu.mx, EGR 2025
% Based on original idea by Chad A. Greene

% ------------------ Error checks ------------------
narginchk(2, inf);
assert(numel(x) == numel(y), 'x and y must have the same number of elements.');
assert(isvector(x), 'x and y must be vectors.');
assert(issorted(x),'x must be monotonically increasing.');

% ------------------ Default values ------------------
thresh = 0;
topcolor = [0.7848 0.4453 0.3341];     % Reddish
bottomcolor = [0.3267 0.5982 0.7311];  % Bluish

% ------------------ Parse inputs ------------------
for i = 1:2:length(varargin)
    switch lower(varargin{i})
        case {'thresh', 'threshold'}
            thresh = varargin{i+1};
        case 'topcolor'
            topcolor = varargin{i+1};
        case 'bottomcolor'
            bottomcolor = varargin{i+1};
    end
end

% ------------------ Prepare data ------------------
x = x(:);
y = y(:);

% Convert datetime to datenum if necessary
isdt = isa(x,'datetime');
if isdt
    xnum = datenum(x);
else
    xnum = x;
end

% NaNs
ind = isfinite(y);
x = x(ind);
y = y(ind);
xnum = xnum(ind);

% Handle threshold(s)
if isscalar(thresh)
    lo = thresh; hi = thresh;
else
    thresh = sort(thresh);
    lo = thresh(1);
    hi = thresh(2);
end

% Prepare fills
xplot = [x; x(end); x(1); x(1)];
yplot = [y; lo; lo; y(1)];

[xct,yct] = polyxpoly(xnum,y,[xnum(1) xnum(end)],[hi hi]);
[xcb,ycb] = polyxpoly(xnum,y,[xnum(1) xnum(end)],[lo lo]);

xtop = [xnum;xct];
ytop = [y;yct];
xbot = [xnum;xcb];
ybot = [y;ycb];

[xtop,ix] = sort(xtop);
ytop = ytop(ix);
[xbot,ix] = sort(xbot);
ybot = ybot(ix);

ytop(ytop<hi) = hi;
ybot(ybot>lo) = lo;

if isdt
    xtop = datetime(xtop,'ConvertFrom','datenum');
    xbot = datetime(xbot,'ConvertFrom','datenum');
end

xtop = [xtop(1);xtop;xtop(end)];
ytop = [hi;ytop;hi];

xbot = [xbot(1);xbot;xbot(end)];
ybot = [lo;ybot;lo];

% ------------------ Plot ------------------
hld = ishold;
hold on;

htop = patch(xtop,ytop,topcolor,'EdgeColor','none');
hbot = patch(xbot,ybot,bottomcolor,'EdgeColor','none');
hlin = plot(xplot,yplot,'k','LineWidth', 0.75);
uistack(hlin,'top')

if ~hld
    hold off;
end

% Clear outputs if not requested
if nargout == 0
    clear hlin htop hbot
end
end
