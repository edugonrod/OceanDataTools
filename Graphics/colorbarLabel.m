function cbh = colorbarLabel(cbh, label, posi)
%COLORBARLABEL Add label to colorbar.
%
% Usage:
%   colorbarLabel('label')
%   colorbarLabel('label',posi)
%   colorbarLabel(cbh,'label')
%   colorbarLabel(cbh,'label',posi)
%
% posi : scaling factor controlling label distance from colorbar.
%
% EGR 201607

% Defaults
if nargin < 3 || isempty(posi)
    posi = 1;
end

% Argument parsing
if nargin == 1
    label = cbh;
    cbh = [];
elseif nargin == 2
    % colorbarLabel(cbh,label)
    if ~isgraphics(cbh,'colorbar')
        posi = label;
        label = cbh;
        cbh = [];
    end
end

% Get or create colorbar
if isempty(cbh)
    cbh = findobj(gcf,'Type','colorbar');
    if numel(cbh) > 1
        warning('Multiple colorbars found. Using first colorbar.')
    end
    if ~isempty(cbh)
        cbh = cbh(1);
    else
        cbh = colorbar;
    end
end

% Apply label
cbh.Label.String  = label;

% Move label closer/farther
p = cbh.Label.Position;
if strcmpi(cbh.Orientation,'vertical')
    p(1) = p(1) * posi;
else
    p(2) = p(2) * posi;
end
cbh.Label.Position = p;

if nargout == 0
    clear cbh
end

