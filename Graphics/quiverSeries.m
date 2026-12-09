function ax = quiverSeries(x,y,u,v,options)
% quiverSeries Plot vector components as one or more series.
%
%   quiverSeries(X,Y,U,V) plots vector components U and V at coordinates
%   X and Y. A scalar Y defines a vertical base, while a scalar X defines
%   a horizontal base.
%
%   Options:
%       Mode       - "normal", "tiled", or "alone"
%       Orientation- "vertical" or "horizontal" for tiled mode
%       Step       - Observation interval
%       Scale      - Quiver scale factor; 0 disables autoscaling
%       Pivot      - "tail", "middle", or "tip"
%       Color      - Optional color specification
%       LineWidth  - Line width
%       MaxHeadSize- Maximum arrowhead size

arguments
    x
    y
    u (:,:) double
    v (:,:) double
    options.Mode = "normal"
    options.Orientation = "vertical"
    options.Step (1,1) double {mustBeInteger,mustBePositive} = 1
    options.Scale (1,1) double = NaN
    options.Color = []
    options.LineWidth (1,1) double {mustBePositive} = 0.5
    options.MaxHeadSize (1,1) double {mustBeNonnegative} = 0.5
end

% Data
if ~isequal(size(u),size(v))
    error('U and V must have the same size.')
end
[nObs,nSeries] = size(u);
if nObs < 1 || nSeries < 1
    error('U and V must not be empty.')
end

if ~ismember(lower(options.Orientation),["vertical","horizontal"])
    error('Orientation must be "vertical" or "horizontal".')
end

if isdatetime(x)
    x = datenum(x);
end

xBase = [];
yBase = [];
if isscalar(x)
    xBase = x;
end
if isscalar(y)
    yBase = y;
end
% Coordinates
if isscalar(x) && isscalar(y)
    error('X and Y cannot both be scalar.')
elseif isscalar(y)
    if numel(x) ~= nObs
        error('X must contain one coordinate per observation.')
    end
    x = x(:);
    y = expandBase(y,nSeries);
    x = repmat(x,1,nSeries);
    y = repmat(y,nObs,1);
elseif isscalar(x)
    if numel(y) ~= nObs
        error('Y must contain one coordinate per observation.')
    end
    y = y(:);
    x = expandBase(x,nSeries);
    y = repmat(y,1,nSeries);
    x = repmat(x,nObs,1);
elseif isvector(x) && numel(x) == nObs && isvector(y) && numel(y) == nSeries
    x = repmat(x(:),1,nSeries);
    yBase = y(:).';
    y = repmat(yBase,nObs,1);
else
    if isvector(x) && isvector(y) && numel(x) == nObs && numel(y) == nObs
        x = repmat(x(:),1,nSeries);
        y = repmat(y(:),1,nSeries);
    else
        error('X and Y must be coordinate vectors or use a scalar base.')
    end
end

% Sampling
idx = 1:options.Step:nObs;
x = x(idx,:);
y = y(idx,:);
u = u(idx,:);
v = v(idx,:);

% Plot
switch lower(options.Mode)
    case "normal"
        ax = gca;
        for k = 1:nSeries
            args = getQuiverArgs(options);
            quiver(ax,x(:,k),y(:,k),u(:,k),v(:,k),args{:});
            datetick(ax, 'x', 'keeplimits')
        end
    case "tiled"
        if strcmpi(options.Orientation,"vertical")
            tiledlayout(nSeries,1);
            ax = gobjects(nSeries,1);
        else
            tiledlayout(1,nSeries);
            ax = gobjects(1,nSeries);
        end
        for k = 1:nSeries
            ax(k) = nexttile;
            args = getQuiverArgs(options);
            quiver(ax(k),x(:,k),y(:,k),u(:,k),v(:,k),args{:});
            datetick(ax, 'x', 'keeplimits')
            if isscalar(xBase)
                xline(ax(k),xBase,'k-');
            elseif numel(yBase) == nSeries
                yline(ax(k),yBase(k),'k-');
            elseif isscalar(yBase)
                yline(ax(k),yBase,'k-');
            end
        end
    case "alone"
        ax = gobjects(nSeries,1);
        for k = 1:nSeries
            ax(k) = axes('Parent',figure);
            args = getQuiverArgs(options);
            quiver(ax(k),x(:,k),y(:,k),u(:,k),v(:,k),args{:});
            datetick(ax, 'x', 'keeplimits')
        end
end

if isscalar(yBase)
    yline(ax, yBase, 'k-');
end

if isscalar(xBase)
    xline(ax, xBase, 'k-');
end

if nargout == 0
    clear ax
end
end

function base = expandBase(base,nSeries)
if isscalar(base)
    base = repmat(base,1,nSeries);
elseif isvector(base) && numel(base) == nSeries
    base = base(:).';
else
    error('A base must be a scalar or contain one value per series.')
end
end

function args = getQuiverArgs(options)
args = {'AutoScale','on','LineWidth',options.LineWidth,'MaxHeadSize',options.MaxHeadSize};
if ~isnan(options.Scale)
    if options.Scale == 0
        args(1:2) = {'AutoScale','off'};
    else
        args = [args, {'AutoScaleFactor',options.Scale}];
    end
end
if ~isempty(options.Color)
    args = [args, {'Color',options.Color}];
end
end