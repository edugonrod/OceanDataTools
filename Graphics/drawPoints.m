function positions = drawPoints(n)
%DRAWPOINTS  Interactively draw points and return their coordinates.
%
%   positions = drawpoints
%   positions = drawpoints(n)
%
%   Allows interactive point selection on the current axes using the mouse.
%   Points are displayed as markers and their coordinates are returned in
%   the output array.
%
%   INPUT:
%     n   - optional number of points to capture. If omitted, point
%           selection continues until manually terminated.
%
%   OUTPUT:
%     positions   - Nx2 matrix containing [x y] coordinates of selected
%                   points
%
%   CONTROLS:
%     Left click              add point
%     Right/middle click      finish selection
%     Enter                   finish selection
%     Escape                  cancel and return []
%     Backspace/Delete        remove last point
%
%   NOTES:
%     - Points are drawn on the current axes (gca).
%     - Existing hold state is preserved.
%     - Default axes interactivity is temporarily disabled during point
%       selection.
%
%   EXAMPLES:
%     xy = drawPoints;
%
%     xy = drawPoints(5);
%
%   EGR 20260506 + IA
if nargin < 1
    n = inf;
end

ax = gca;
disableDefaultInteractivity(ax)
fig = ancestor(ax,'figure');
pointer0 = fig.Pointer;
fig.Pointer = 'crosshair';
positions = [];
hp = gobjects(0);
holdstate = ishold(ax);
hold(ax,'on')

while size(positions,1) < n
    waskey = waitforbuttonpress;
    key = get(fig,'CurrentKey');
    sel = get(fig,'SelectionType');
    if ~waskey
        key = '';
    end
    switch key
        case {'return','enter'}
            break
        case 'escape'
            positions = [];
            break
        case {'backspace','delete'}
            if ~isempty(hp)
                delete(hp(end))
                hp(end) = [];
                positions(end,:) = [];
            end
            continue
    end

    switch sel
        case 'normal'
            cp = ax.CurrentPoint;
            xy = cp(1,1:2);
            positions(end+1,:) = xy;
            hp(end+1) = plot(ax,xy(1),xy(2),'k.','markersize',12);
        case {'alt','extend'}
            break
    end
end

if ~holdstate
    hold(ax,'off')
end

fig.Pointer = pointer0;
enableDefaultInteractivity(ax)
