function qh = quiverColor(x, y, u, v, scale, mags, cmapName)
%quiverColor Colored quiver plot with discrete magnitudes and matching colorbar
%
% Inputs:
%   x, y      - coordinate vectors or matrices
%   u, v      - vector components (matrices)
%   scale     - quiver scale factor (0 for auto)
%   mags      - vector with bin edges for magnitudes (e.g., 0:2:12)
%   cmapName  - colormap name (default 'turbo')
%
% Output:
%   qh        - vector of quiver handles (one per color bin)
%
% Example:
%   quiverColor(lon, lat, u, v, 0, 0:2:12, 'jet')

narginchk(4, 7)
if nargin < 5 || isempty(scale)
    scale = 0;
end
if nargin < 6 || isempty(mags)
    mags = linspace(0, max(hypot(u(:), v(:))), 11);
end
if nargin < 7 || isempty(cmapName)
    cmapName = 'turbo';
end

% Asegurar malla si x,y son vectores
if isvector(x) && isvector(y) && (~isequal(size(x),size(u)) || ~isequal(size(y),size(v)))
    [x, y] = meshgrid(x, y);
end

% Calcular magnitudes y número de colores
mag = hypot(u, v);
mag(mag < mags(1)) = mags(1);
mag(mag > mags(end)) = mags(end);
nc = numel(mags) - 1;

% Colormap discreto con nc colores
fullCmap = feval(cmapName, 256);
cmapIdx = round(linspace(1, 256, nc));
cmap = fullCmap(cmapIdx, :);

% Discretizar las magnitudes
binIdx = discretize(mag, mags);

% Asignar fuera de rango a los extremos
binIdx(mag < mags(1))  = 1;
binIdx(mag >= mags(end)) = nc;
binIdx(isnan(binIdx)) = 1;

% Limpiar eje y graficar
ax = gca;
wasHold = ishold(ax);
if ~wasHold
    cla(ax)
end
hold(ax,'on')

qh = gobjects(nc, 1);

for i = 1:nc
    ix = binIdx == i;
    if any(ix(:))
        if scale == 0
            qh(i) = quiver(x(ix), y(ix), u(ix), v(ix), ...
                'AutoScale','on', ...
                'Color', cmap(i,:), ...
                'LineWidth', 1.5, ...
                'MaxHeadSize', 0.5);
        else
            qh(i) = quiver(x(ix), y(ix), u(ix), v(ix), ...
                'AutoScale','on', ...
                'AutoScaleFactor', scale, ...
                'Color', cmap(i,:), ...
                'LineWidth', 1.5, ...
                'MaxHeadSize', 0.5);
        end
    end
end

% Establecer colormap y límites de color
colormap(gca, cmap);
clim(gca,[mags(1), mags(end)]);  % ← uso correcto de clim

% Configurar colorbar con ticks en los bordes
cb = colorbar;
cb.Ticks = mags;
cb.TickLabels = string(mags);
cb.TickLabelInterpreter = 'none';

if ~wasHold
    hold(ax,'off')
end

if nargout == 0
    clear qh
end

