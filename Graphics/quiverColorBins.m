function qh = quiverColorBins(x, y, u, v, options)
%QUIVERCOLORBins Plot a vector field with colors representing vector magnitude.
%   QUIVERCOLORBins(X, Y, U, V) plots the vector field defined by U and V at
%   the coordinates specified by X and Y. Vector colors represent their
%   magnitudes.
%
%   QUIVERCOLORBins([], [], U, V) generates coordinates automatically from the
%   dimensions of U and V.
%
%   QUIVERCOLORBins(..., Name=Value) specifies additional plotting options.
%
%   Options:
%       Scale             Scaling factor for vector lengths (default: 0).
%       Bins              Magnitude intervals used to classify vectors.
%       ColorMap          Colormap name (default: "turbo").
%       ColorBar          Show the discrete colorbar (default: true).
%       Step              Subsampling factor (default: 1).
%                         Selects every Step-th point along each dimension.
%                         For example, Step=2 plots every other point,
%                         reducing the number of vectors displayed.
%
%   Examples:
%       quiverColorBins([], [], u, v)
%       quiverColorBins(lon, lat, u, v)
%       quiverColorBins([], [], u, v, Scale=0, Bins=0:0.2:1)
%       quiverColorBins(lon, lat, u, v, Bins=0:2:12, ColorMap="jet")
%
%   See also QUIVER, QUIVER3, COLORMAP.
%
%   EGR 20261017 + IA help

arguments
    x
    y
    u
    v
    options.Scale (1,1) double = 0
    options.Bins = []
    options.Limits = []
    options.ColorMap = "turbo"
    options.ColorBar (1, 1) logical = true
    options.Step (1,1) double {mustBeInteger, mustBePositive} = 1
end

if isempty(x) && isempty(y)
    [x, y] = deal(1:size(u, 2), 1:size(u, 1));
elseif isempty(x) || isempty(y)
    error('X and Y must both be empty or both be specified.')
end

scale = options.Scale;
cmapName = options.ColorMap;
step = options.Step;

% Validar dimensiones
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

% Submuestrear el campo vectorial
if step > 1
    idxX = 1:step:size(u, 2);
    idxY = 1:step:size(u, 1);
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

% Calcular magnitudes
mag = hypot(u, v);
if any(isinf(mag(:)))
    error('U and V must not contain Inf values.')
end
if all(isnan(mag(:)) | mag(:) == 0)
    warning('U and V contain no nonzero finite magnitudes to plot.')
    qh = gobjects(0);
    return
end

% Definir y validar intervalos
bins = options.Bins;
limits = options.Limits;
if isempty(bins)
    magMax = max(mag(:), [], 'omitnan');
    bins = linspace(0, magMax, 11);
elseif isscalar(bins)
    if ~isfinite(bins) || bins < 1 || bins ~= fix(bins)
        error('Bins must be a positive integer when specified as a scalar.')
    end
    if isempty(limits)
        magMax = max(mag(:), [], 'omitnan');
        limits = [0 floor(magMax)];
        if limits(2) <= limits(1)
            limits(2) = magMax;
        end
    elseif ~isvector(limits) || numel(limits) ~= 2 || ...
            any(~isfinite(limits)) || limits(1) >= limits(2)
        error('Limits must be a finite, increasing two-element vector.')
    end
    bins = linspace(limits(1), limits(2), bins + 1);
elseif ~isvector(bins) || any(~isfinite(bins)) || any(diff(bins) <= 0)
    error('Bins must be a finite, strictly increasing vector.')
end

if numel(bins) < 2
    error('Bins must define at least one interval.')
end

mag(mag < bins(1)) = bins(1);
mag(mag > bins(end)) = bins(end);
nc = numel(bins) - 1;

% Colormap discreto con nc colores
fullCmap = feval(cmapName, 256);
cmapIdx = round(linspace(1, 256, nc));
cmap = fullCmap(cmapIdx, :);

% Discretizar las magnitudes
binIdx = discretize(mag, bins);

% Asignar fuera de rango a los extremos
binIdx(mag < bins(1))  = 1;
binIdx(mag >= bins(end)) = nc;

% Limpiar eje y graficar
ax = gca;
wasHold = ishold(ax);
if ~wasHold
    cla(ax)
end
hold(ax,'on')
qh = gobjects(nc,1);
for i = 1:nc
    ix = binIdx == i;
    if any(ix(:))
        ui = zeros(size(u));
        vi = zeros(size(v));
        magi = mag(ix);
        uiClass = u(ix);
        viClass = v(ix);
        valid = magi > 0;
        uii = zeros(size(magi));
        vii = zeros(size(magi));
        uii(valid) = i * uiClass(valid) ./ magi(valid);
        vii(valid) = i * viClass(valid) ./ magi(valid);
        ui(ix) = uii;
        vi(ix) = vii;
        qh(i) = quiver(ax,x,y,ui,vi,scale,'Color',cmap(i,:),'LineWidth',1.5,'MaxHeadSize',0.5);
    end
end

% Establecer colormap y límites de color
colormap(ax,cmap)
clim(ax,[0.5 nc + 0.5])

% Configurar colorbar
if options.ColorBar
    cb = colorbar(ax);
    cb.Ticks = 1:nc;
    cb.TickLabels = arrayfun(@(i) sprintf('%.2f–%.2f', bins(i), bins(i + 1)), 1:nc, 'UniformOutput', false);
    cb.TickLabelInterpreter = 'none';
    % cb.TickLabelRotation = 90;
    cb.Limits = [0.5, nc + 0.5];
end

if ~wasHold
    hold(ax,'off')
end
if nargout == 0
    clear qh
end
