function qh = quiverColor(x, y, u, v, options)
%QUIVERCOLOR Plot a vector field with colors representing vector magnitude.
%   QUIVERCOLOR(X, Y, U, V) plots the vector field defined by U and V at
%   coordinates X and Y. Vector colors represent their magnitudes.
%
%   QUIVERCOLOR([], [], U, V) generates coordinates automatically.
%
%   QUIVERCOLOR(..., Name=Value) specifies additional plotting options.
%
%   Options:
%       Scale             Scaling factor (default: 0).
%       NColors           Number of colors (default: 64).
%       NTicks            Number of colorbar tick marks (default: 11).
%       Limits            Magnitude limits (default: automatic).
%       ColorMap          Colormap name (default: "turbo").
%       ColorBar          Show the colorbar (default: true).
%       Step              Subsampling factor (default: 1).
%
%   Examples:
%       quiverColor([], [], u, v)
%       quiverColor(lon, lat, u, v)
%       quiverColor(lon, lat, u, v, NColors=128)
%       quiverColor(lon, lat, u, v, Limits=[0, 10])
%       quiverColor(lon, lat, u, v, ColorMap="parula")
%
%   See also QUIVER, QUIVER3.
%
%   EGR 20261017 + IA help

arguments
    x
    y
    u
    v
    options.Scale (1, 1) double = 0
    options.NColors (1, 1) double {mustBeInteger, mustBePositive} = 64
    options.NTicks (1, 1) double {mustBeInteger, mustBePositive} = 11
    options.Limits = []
    options.ColorMap = "turbo"
    options.ColorBar (1, 1) logical = true
    options.Step (1, 1) double {mustBeInteger, mustBePositive} = 1
end

if isempty(x) && isempty(y)
    [x, y] = deal(1:size(u, 2), 1:size(u, 1));
elseif isempty(x) || isempty(y)
    error('X and Y must both be empty or both be specified.')
end

if ~isequal(size(u), size(v))
    error('U and V must have the same size.')
end
if isvector(x) && isvector(y)
    if numel(x) ~= size(u, 2) || numel(y) ~= size(u, 1)
        error('X and Y must match the columns and rows of U and V.')
    end
elseif ~isequal(size(x), size(u)) || ~isequal(size(y), size(u))
    error('X and Y must match the size of U and V.')
end

if options.Step > 1
    idxX = 1:options.Step:size(u, 2);
    idxY = 1:options.Step:size(u, 1);
    u = u(idxY, idxX);
    v = v(idxY, idxX);
    if isvector(x) && isvector(y)
        x = x(idxX);
        y = y(idxY);
    else
        x = x(idxY, idxX);
        y = y(idxY, idxX);
    end
end

mag = hypot(u, v);
if any(isinf(mag(:)))
    error('U and V must not contain Inf values.')
end
valid = isfinite(mag) & mag > 0;
if ~any(valid(:))
    warning('U and V contain no nonzero finite magnitudes to plot.')
    qh = gobjects(0);
    return
end

limits = options.Limits;
if isempty(limits)
    limits = [0, max(mag(valid))];
elseif ~isnumeric(limits) || ~isreal(limits) || ...
        ~isvector(limits) || numel(limits) ~= 2 || ...
        any(~isfinite(limits)) || limits(1) >= limits(2)
    error('Limits must be a finite, increasing two-element vector.')
end

nColors = options.NColors;
if limits(1) == limits(2)
    limits = limits + [-1, 1] * eps(limits(1));
end
bins = linspace(limits(1), limits(2), nColors + 1);

magPlot = mag;
magPlot(magPlot < limits(1)) = limits(1);
magPlot(magPlot > limits(2)) = limits(2);
binIdx = discretize(magPlot, bins);
binIdx(magPlot == bins(end)) = nColors;

fullCmap = feval(options.ColorMap, 256);
cmapIdx = round(linspace(1, 256, nColors));
cmap = fullCmap(cmapIdx, :);

ax = gca;
wasHold = ishold(ax);
if ~wasHold
    cla(ax)
end
hold(ax, 'on')
qh = gobjects(nColors, 1);
for i = 1:nColors
    idx = binIdx == i & valid;
    if any(idx(:))
        ui = u;
        vi = v;
        ui(~idx) = NaN;
        vi(~idx) = NaN;
        qh(i) = quiver(ax, x, y, ui, vi, options.Scale, ...
            'Color', cmap(i, :), 'LineWidth', 1.5, 'MaxHeadSize', 0.5);
    end
end

colormap(ax, cmap)
clim(ax, [limits(1), limits(2)])
if options.ColorBar
    cb = colorbar(ax);
    cb.Limits = limits;
    cb.Ticks = linspace(limits(1), limits(2), options.NTicks);
    cb.TickLabels = compose('%.2g', cb.Ticks);
    cb.TickLabelInterpreter = 'none';
end

if ~wasHold
    hold(ax, 'off')
end
if nargout == 0
    clear qh
end
