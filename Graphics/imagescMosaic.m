function [ax, cb] = imagescMosaic(data,lonvec,latvec,options)


arguments
    data
    lonvec
    latvec
    options.Grid = []
    options.Clims = []
    options.Colormap = []
    options.Pivot = []
    options.Titles = []
    options.Land = false
    options.LandColor = '#E8D7B9'
    options.Scale = 'linear'
end

assert(ndims(data)==3,'data must be a 3-D array.')
assert(isvector(lonvec),'lonvec must be a vector.')
assert(isvector(latvec),'latvec must be a vector.')
assert(size(data,2)==numel(lonvec),'The second dimension of data must match lonvec.')
assert(size(data,1)==numel(latvec),'The first dimension of data must match latvec.')

nlayer = size(data,3);
if isempty(options.Grid)
    if nlayer > 12
        error('Grid must be specified for more than 12 layers.')
    end
    gridlist = [1 1;2 1;3 1;2 2;3 2;3 2;4 2;4 2;3 3;5 2;4 3;4 3];
    grid = gridlist(nlayer,:);
else
    grid = options.Grid;
end
nplots = min(nlayer,prod(grid));

if options.Land
    latlims = [min(latvec) max(latvec)];
    lonlims = [min(lonvec) max(lonvec)];
    land = gshhgLand(latlims,lonlims,'h');
end

if isempty(options.Colormap)
    fig = figure;
else
    fig = figure('Colormap',options.Colormap);
end
tiledlayout(fig,grid(1),grid(2),'TileSpacing','compact','Padding','compact')
ax = gobjects(nplots,1);
for k = 1:nplots
    ax(k) = nexttile;
    layer = data(:,:,k);
    if strcmpi(options.Scale,'log')
        layer(layer<=0) = NaN;
        layer = log10(layer);
    end
    imagescNaN(lonvec,latvec,layer)
    if options.Land
        mapshow(land,'FaceColor',options.LandColor)
    end
    set(gca,'TickDir','out')
    box on
    axis([minmax(lonvec),minmax(latvec)])
    daspect([1,1,1])
    if k <= nplots-grid(2)
        set(gca,'XTickLabel',[])
    end
    if mod(k-1,grid(2)) ~= 0
        set(gca,'YTickLabel',[])
    end
end

% Limits
if ~isempty(options.Clims)
    clims = options.Clims;
elseif ~isempty(options.Pivot)
    dmax = max(abs(data(:)-options.Pivot),[],'omitnan');
    clims = options.Pivot + [-dmax dmax];
elseif strcmpi(options.Scale,'log')
    valid = data(data>0);
    clims = [min(valid,[],'omitnan') max(valid,[],'omitnan')];
else
    clims = [];
end
if ~isempty(clims)
    if strcmpi(options.Scale,'log')
        clim(ax,log10(clims))
    else
        clim(ax,clims)
    end
end

% Titles
if ~isempty(options.Titles)
    titles = options.Titles;
    if ischar(titles) || isstring(titles)
        titles = cellstr(titles);
    end
    for k = 1:min(numel(ax),numel(titles))
        title(ax(k),titles{k})
    end
end

cb = colorbar;
if strcmpi(options.Scale,'log')
    cb = logbar(cb,clims);
end
cb.Layout.Tile = 'east';
