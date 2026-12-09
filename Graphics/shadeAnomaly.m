function [hlin, htop, hbot] = shadeAnomaly(x, y, options)
%shadeAnomaly  Plots anomalies as shaded regions above/below a threshold.
%
%   shadeAnomaly(x,y) plots y as a line with shaded regions above and below
%   the threshold. For a matrix y, each column is plotted as a separate
%   series.
%
%   shadeAnomaly(...,thresh=T) sets the threshold. T can be a scalar or a
%   two-element vector [low high]. Default is 0.
%
%   shadeAnomaly(...,topcolor=C1,bottomcolor=C2) sets the colors of the
%   upper and lower shaded regions.
%
%   shadeAnomaly(...,Mode=M) controls the layout. M can be 'separate'
%   (default), with one figure per series, or 'tiled', with all series
%   displayed in a single tiled figure.
%
%   shadeAnomaly(...,ylimits=L) sets the y-axis limits. L can be empty ([]),
%   a scalar v (equivalent to [-v v]), or a two-element vector [low high].
%
%   [hlin,htop,hbot] = shadeAnomaly(...) returns handles to the line and
%   shaded patches for each series.
%
%   x can be numeric or datetime. y can be a vector, matrix, or table.
%   For a table, the table is converted internally to an array using
%   table2array. The rows of y must correspond to x.
%
%   Example:
%       t = datetime(2023,1,1) + calmonths(0:11);
%       y = [sin(2*pi*(0:11)/12)' cos(2*pi*(0:11)/12)'];
%       shadeAnomaly(t,y,Mode='tiled',ylimits=1);
%
% Author: Adapted and simplified by egonzale@cicese.edu.mx, EGR 2024
% Based on original idea by Chad A. Greene
arguments
    x
    y
    options.thresh = 0
    options.topcolor = [0.7848 0.4453 0.3341]
    options.bottomcolor = [0.3267 0.5982 0.7311]
    options.Mode = 'separate'
    options.ylimits = []
end

if ~isempty(options.ylimits) && isscalar(options.ylimits)
    options.ylimits = [-options.ylimits options.ylimits];
end

assert(isvector(x), 'x must be a vector.');
assert(issorted(x),'x must be monotonically increasing.');

% Convert datetime to datenum if necessary
isdt = isa(x,'datetime');
if isdt
    xnum = datenum(x);
else
    xnum = x;
end

x = x(:);
if istable(y)
    assert(height(y) == numel(x), 'x and y must have the same number of rows.');
    y = table2array(y);
else
    assert(size(y,1) == numel(x), 'x and y must have the same number of rows.');
end

if isvector(y)
    y = y(:);
end

nseries = size(y,2);
% handles
hlin = gobjects(nseries,1);
htop = gobjects(nseries,1);
hbot = gobjects(nseries,1);
switch lower(options.Mode)
    case 'separate'
        for k = 1:nseries
            if k > 1
                figure
            end
            [hlin(k),htop(k),hbot(k)] = shadeOne(x,y(:,k),xnum,isdt,options);
            if ~isempty(options.ylimits)
                ylim(options.ylimits)
            end
        end
    case 'tiled'
        tiledlayout(nseries,1,'TileSpacing','compact','Padding','compact')
        for k = 1:nseries
            nexttile
            [hlin(k),htop(k),hbot(k)] = shadeOne(x,y(:,k),xnum,isdt,options);
            if ~isempty(options.ylimits)
                ylim(options.ylimits)
            end
            grid on
            ax = gca;
            if k < nseries
                ax.XTickLabel = [];
            end
        end
    otherwise
        error('Unknown Mode: %s',options.Mode)
end

if nargout == 0
    clear hlin htop hbot
end

end

function [hlin,htop,hbot] = shadeOne(x,y,xnum,isdt,options)

% NaNs
ind = isfinite(y);
x = x(ind);
y = y(ind);
xnum = xnum(ind);

% Handle threshold(s)
if isscalar(options.thresh)
    lo = options.thresh; hi = options.thresh;
else
    options.thresh = sort(options.thresh);
    lo = options.thresh(1);
    hi = options.thresh(2);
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

%Plots
hld = ishold;
hold on;

htop = patch(xtop,ytop,options.topcolor,'EdgeColor','none');
hbot = patch(xbot,ybot,options.bottomcolor,'EdgeColor','none');
hlin = plot(xplot,yplot,'k','LineWidth', 0.75);
uistack(hlin,'top')

if ~hld
    hold off;
end

end
