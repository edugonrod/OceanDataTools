%COLORBARPRO Create an enhanced colorbar.
%   CB = COLORBARPRO creates a colorbar for the current axes.
%
%   CB = COLORBARPRO(AX) creates a colorbar associated with axes AX.
%
%   Main properties:
%       Location      'eastoutside', 'westoutside', 'northoutside',
%                     'southoutside', or 'layout'
%       Extend        'neither', 'min', 'max', or 'both'
%       Scale         'linear' or 'log'
%       Limits        Color limits [min max]
%       Colormap      Colormap used by the colorbar
%       NLevels       Number of color levels. Use 0 for 256 levels.
%       NTicks        Number of ticks
%       TickLocation  'edges' or 'centers'
%       ColorbarLabel Colorbar label
%
%   Example:
%       cb = colorbarpro;
%       cb.Limits = [0.1, 100];
%       cb.Scale = 'log';
%       cb.Extend = 'both';
%
%   An existing MATLAB colorbar can be replaced directly with:
%       colorbarpro
%
%   The colorbar can be removed with:
%       delete(cb)
%
%   See also COLORBAR, COLORMAP, CLIM.
%

classdef colorbarpro < handle

    properties
        Parent
        Position = [0.88, 0.15, 0.03, 0.70]
        Location = 'eastoutside'
        Extend = 'neither'
        Colormap = []
        Limits = []
        Scale = 'linear'
        NLevels = 256
        NTicks = []
        TickLocation = 'edges'
        ColorbarLabel = ''
    end

    properties (SetAccess = private)
        Axes
        Outline = matlab.graphics.primitive.Line.empty
        ParentPosition
        Fill = matlab.graphics.primitive.Patch.empty
        TickLabels = matlab.graphics.primitive.Text.empty
        Label = matlab.graphics.primitive.Text.empty
        Ticks = matlab.graphics.primitive.Line.empty
        LineWidth = 1
        EdgeColor = 'k'
        ExtendLength = 0.05
        TickOffset = 0.3
        ColorbarLabelOffset = [2, 1]
        TickLength = 0.3
        Orientation = 'vertical'
    end

    methods
        function obj = colorbarpro(h)
            fontSize = get(groot,'defaultAxesFontSize');
            isLayout = false;
            if nargin < 1
                h = findobj(gcf,'Type','ColorBar');
                if isempty(h)
                    h = gca;
                end
            end
            if isa(h,'matlab.graphics.illustration.ColorBar')
                parent = h.Axes;
                isLayout = strcmp(h.Location,'layout');
                colorbarPosition = h.Position;
                fontSize = h.FontSize;
                delete(h)
            elseif isa(h,'matlab.graphics.axis.Axes')
                parent = h;
                cb = findobj(parent,'Type','ColorBar');
                delete(cb)
            else
                error('Input must be an axes or colorbar handle.')
            end
            obj.Parent = parent;
            obj.ParentPosition = parent.Position;
            obj.createAxes
            obj.createOutline
            obj.createFill
            obj.createTicks
            obj.createLabel
            [obj.TickLabels.FontSize] = deal(fontSize);
            if isLayout
                obj.Location = 'layout';
                obj.Axes.Position = colorbarPosition;
            else
                obj.updateAxes
            end
        end

        function delete(obj)
            if ~isempty(obj.Axes) && isvalid(obj.Axes)
                delete(obj.Axes)
            end
        end

        function set.Extend(obj,value)
            obj.Extend = value;
            obj.createOutline
            obj.createFill
            obj.createTicks
        end

        function set.Colormap(obj,value)
            obj.Colormap = value;
            obj.createFill
        end

        function set.NLevels(obj,value)
            if ~isscalar(value) || ~isnumeric(value) || value < 0 || value ~= fix(value)
                error('NLevels must be a nonnegative integer.')
            end
            if value == 0
                value = 256;
            end
            obj.NLevels = value;
            obj.createFill
        end

        function set.NTicks(obj,value)
            obj.NTicks = value;
            obj.createTicks
        end

        function set.TickLocation(obj,value)
            obj.TickLocation = value;
            obj.createTicks
        end

        function set.Limits(obj,value)
            obj.Limits = value;
            if strcmp(obj.Scale,'log')
                clim(obj.Parent,log10(value))
            else
                clim(obj.Parent,value)
            end
            obj.createFill
            obj.createTicks
        end

        function set.Scale(obj,value)
            if ~ismember(value,{'linear','log'})
                error('Scale must be ''linear'' or ''log''.')
            end
            obj.Scale = value;
            if strcmp(value,'log')
                if isempty(obj.Limits)
                    obj.Limits = 10.^clim(obj.Parent);
                else
                    clim(obj.Parent,log10(obj.Limits))
                end
            elseif ~isempty(obj.Limits)
                clim(obj.Parent,obj.Limits)
            end
            obj.createFill
            obj.createTicks
        end

        function set.ColorbarLabel(obj,value)
            obj.ColorbarLabel = value;
            obj.createLabel
            obj.updateAxes
        end

        function set.Location(obj,value)
            if ~ismember(value,{'eastoutside','westoutside','northoutside','southoutside','layout'})
                error('Location must be ''eastoutside'', ''westoutside'', ''northoutside'', ''southoutside'', or ''layout''.')
            end
            obj.Location = value;
            if strcmp(value,'layout')
                return
            elseif ismember(value,{'eastoutside','westoutside'})
                obj.Orientation = 'vertical';
            elseif ismember(value,{'northoutside','southoutside'})
                obj.Orientation = 'horizontal';
            end
            obj.updateAxes
            obj.createOutline
            obj.createFill
            obj.createTicks
            obj.createLabel
        end
    end

    methods %(Access = private)
        function createAxes(obj)
            fig = ancestor(obj.Parent,'figure');
            p = obj.Parent.Position;
            gap = 0.015;
            width = 0.03;
            obj.Axes = axes('Parent',fig,'Position',[p(1)+p(3)+gap p(2) width p(4)],...
                'Color','none','XLim',[0 1],'YLim',[0 1], 'XTick',[], ...
                'YTick',[],'XColor','none','YColor','none', 'Box','off');
        end

        function createOutline(obj)
            switch obj.Orientation
                case 'vertical'
                    switch obj.Extend
                        case 'neither'
                            x = [0, 1, 1, 0, 0];
                            y = [0, 0, 1, 1, 0];
                        case 'min'
                            x = [0, 1, 1, 0.5, 0, 0];
                            y = [1, 1, obj.ExtendLength, 0, obj.ExtendLength, 1];
                        case 'max'
                            x = [0.5, 1, 1, 0, 0, 0.5];
                            y = [1, 1 - obj.ExtendLength, 0, 0, 1 - obj.ExtendLength, 1];
                        case 'both'
                            x = [0.5, 1, 1, 0.5, 0, 0, 0.5];
                            y = [1, 1 - obj.ExtendLength, obj.ExtendLength, 0, obj.ExtendLength, 1 - obj.ExtendLength, 1];
                    end
                case 'horizontal'
                    switch obj.Extend
                        case 'neither'
                            x = [0, 0, 1, 1, 0];
                            y = [0, 1, 1, 0, 0];
                        case 'min'
                            x = [0, obj.ExtendLength, 1, 1, obj.ExtendLength, 0];
                            y = [0.5, 0, 0, 1, 1, 0.5];
                        case 'max'
                            x = [0, 1 - obj.ExtendLength, 1, 1 - obj.ExtendLength, 0, 0];
                            y = [0, 0, 0.5, 1, 1, 0];
                        case 'both'
                            x = [0, obj.ExtendLength, 1 - obj.ExtendLength, 1, 1 - obj.ExtendLength, obj.ExtendLength, 0];
                            y = [0.5, 0, 0, 0.5, 1, 1, 0.5];
                    end
            end
            if isempty(obj.Outline) || ~isvalid(obj.Outline)
                obj.Outline = line(obj.Axes,x,y,...
                    'Color',obj.EdgeColor,'LineWidth',obj.LineWidth,'Clipping','off');
            else
                obj.Outline.XData = x;
                obj.Outline.YData = y;
            end
        end

        function [cmap, limits, nlevels] = getColorData(obj)
            if isempty(obj.Colormap)
                cmap = colormap(obj.Parent);
            else
                cmap = obj.Colormap;
            end
            if isempty(obj.Limits)
                limits = clim(obj.Parent);
            else
                limits = obj.Limits;
            end
            if isempty(obj.NLevels)
                nlevels = size(cmap, 1);
            else
                nlevels = obj.NLevels;
            end
            if nlevels ~= size(cmap,1)
                index = round(linspace(1,size(cmap,1),nlevels));
                cmap = cmap(index,:);
            end
        end

        function [x,y] = getGeometry(obj)
            switch obj.Orientation
                case 'vertical'
                    switch obj.Extend
                        case 'neither'
                            x = [0, 1, 1, 0];
                            y = [0, 0, 1, 1];
                        case 'min'
                            x = [0, 1, 1, 0.5, 0];
                            y = [1, 1, obj.ExtendLength, 0, obj.ExtendLength];
                        case 'max'
                            x = [0.5, 1, 1, 0, 0];
                            y = [1, 1 - obj.ExtendLength, 0, 0, 1 - obj.ExtendLength];
                        case 'both'
                            x = [0.5, 1, 1, 0.5, 0, 0];
                            y = [1, 1 - obj.ExtendLength, obj.ExtendLength, 0, obj.ExtendLength, 1 - obj.ExtendLength];
                        otherwise
                            error('Extend option not implemented yet.')
                    end
                case 'horizontal'
                    switch obj.Extend
                        case 'neither'
                            x = [0, 0, 1, 1];
                            y = [0, 1, 1, 0];
                        case 'min'
                            x = [0, obj.ExtendLength, 1, 1, obj.ExtendLength];
                            y = [0.5, 0, 0, 1, 1];
                        case 'max'
                            x = [0, 1 - obj.ExtendLength, 1, 1 - obj.ExtendLength, 0, 0];
                            y = [0, 0, 0.5, 1, 1, 0];
                        case 'both'
                            x = [0, obj.ExtendLength, 1 - obj.ExtendLength, 1, 1 - obj.ExtendLength, obj.ExtendLength, 0];
                            y = [0.5, 0, 0, 0.5, 1, 1, 0.5];
                    end
            end
        end

        function segments = splitGeometry(obj,x,y,nlevels)
            segments = struct('x',cell(1,nlevels),'y',cell(1,nlevels));
            switch obj.Extend
                case 'neither'
                    xmin = min(x);
                    xmax = max(x);
                    ymin = min(y);
                    ymax = max(y);
                    if strcmp(obj.Orientation,'vertical')
                        edges = linspace(ymin,ymax,nlevels+1);
                        for k = 1:nlevels
                            segments(k).x = [xmin xmax xmax xmin ];
                            segments(k).y = [edges(k) edges(k) edges(k+1) edges(k+1) ];
                        end
                    else
                        edges = linspace(xmin,xmax,nlevels+1);
                        for k = 1:nlevels
                            segments(k).x = [edges(k) edges(k+1) edges(k+1) edges(k) ];
                            segments(k).y = [ymin ymin ymax ymax ];
                        end
                    end

                case 'min'
                    segments = struct('x', cell(1, nlevels+1), 'y', cell(1, nlevels+1));
                    if strcmp(obj.Orientation, 'vertical')
                        segments(1).x = x([3, 4, 5]);
                        segments(1).y = y([3, 4, 5]);
                        xr = x([1, 2, 3, 5]);
                        yr = y([1, 2, 3, 5]);
                    else
                        segments(1).x = x([1, 2, 5]);
                        segments(1).y = y([1, 2, 5]);
                        xr = x([2, 3, 4, 5]);
                        yr = y([2, 3, 4, 5]);
                    end
                    xmin = min(xr);
                    xmax = max(xr);
                    ymin = min(yr);
                    ymax = max(yr);
                    if strcmp(obj.Orientation, 'vertical')
                        edges = linspace(ymin, ymax, nlevels+1);
                        for k = 1:nlevels
                            segments(k+1).x = [xmin, xmax, xmax, xmin];
                            segments(k+1).y = [edges(k), edges(k), edges(k+1), edges(k+1)];
                        end
                    else
                        edges = linspace(xmin, xmax, nlevels+1);
                        for k = 1:nlevels
                            segments(k+1).x = [edges(k), edges(k+1), edges(k+1), edges(k)];
                            segments(k+1).y = [ymin, ymin, ymax, ymax];
                        end
                    end

                case 'max'
                    segments = struct('x', cell(1, nlevels+1), 'y', cell(1, nlevels+1));
                    if strcmp(obj.Orientation, 'vertical')
                        xt = x([1, 2, 5]);
                        yt = y([1, 2, 5]);
                        xr = x([5, 2, 3, 4]);
                        yr = y([5, 2, 3, 4]);
                    else
                        xt = x([2, 3, 4]);
                        yt = y([2, 3, 4]);
                        xr = x([1, 2, 4, 5]);
                        yr = y([1, 2, 4, 5]);
                    end
                    xmin = min(xr);
                    xmax = max(xr);
                    ymin = min(yr);
                    ymax = max(yr);
                    if strcmp(obj.Orientation, 'vertical')
                        edges = linspace(ymin, ymax, nlevels+1);
                        for k = 1:nlevels
                            segments(k).x = [xmin, xmax, xmax, xmin];
                            segments(k).y = [edges(k), edges(k), edges(k+1), edges(k+1)];
                        end
                    else
                        edges = linspace(xmin, xmax, nlevels+1);
                        for k = 1:nlevels
                            segments(k).x = [edges(k), edges(k+1), edges(k+1), edges(k)];
                            segments(k).y = [ymin, ymin, ymax, ymax];
                        end
                    end
                    segments(nlevels+1).x = xt;
                    segments(nlevels+1).y = yt;

                case 'both'
                    segments = struct('x', cell(1, nlevels+2), 'y', cell(1, nlevels+2));
                    if strcmp(obj.Orientation, 'vertical')
                        segments(1).x = x([3, 4, 5]);
                        segments(1).y = y([3, 4, 5]);
                        segments(nlevels+2).x = x([1, 2, 6]);
                        segments(nlevels+2).y = y([1, 2, 6]);
                        xr = x([6, 2, 3, 5]);
                        yr = y([6, 2, 3, 5]);
                    else
                        segments(1).x = x([1, 2, 6]);
                        segments(1).y = y([1, 2, 6]);
                        segments(nlevels+2).x = x([3, 4, 5]);
                        segments(nlevels+2).y = y([3, 4, 5]);
                        xr = x([2, 3, 5, 6]);
                        yr = y([2, 3, 5, 6]);
                    end
                    xmin = min(xr);
                    xmax = max(xr);
                    ymin = min(yr);
                    ymax = max(yr);
                    if strcmp(obj.Orientation, 'vertical')
                        edges = linspace(ymin, ymax, nlevels+1);
                        for k = 1:nlevels
                            segments(k+1).x = [xmin, xmax, xmax, xmin];
                            segments(k+1).y = [edges(k), edges(k), edges(k+1), edges(k+1)];
                        end
                    else
                        edges = linspace(xmin, xmax, nlevels+1);
                        for k = 1:nlevels
                            segments(k+1).x = [edges(k), edges(k+1), edges(k+1), edges(k)];
                            segments(k+1).y = [ymin, ymin, ymax, ymax];
                        end
                    end
            end
        end

        function createFill(obj)
            [cmap, ~, nlevels] = obj.getColorData;
            [x, y] = obj.getGeometry;
            segments = obj.splitGeometry(x, y, nlevels);
            nsegments = length(segments);
            if isempty(obj.Fill) || length(obj.Fill) ~= nsegments || any(~isvalid(obj.Fill))
                delete(obj.Fill(isvalid(obj.Fill)))
                obj.Fill = matlab.graphics.primitive.Patch.empty;
                for k = 1:nsegments
                    switch obj.Extend
                        case 'neither'
                            color = cmap(k, :);
                        case 'min'
                            if k == 1
                                color = cmap(1, :);
                            else
                                color = cmap(k-1, :);
                            end
                        case 'max'
                            if k == nsegments
                                color = cmap(end, :);
                            else
                                color = cmap(k, :);
                            end
                        case 'both'
                            if k == 1
                                color = cmap(1, :);
                            elseif k == nsegments
                                color = cmap(end, :);
                            else
                                color = cmap(k-1, :);
                            end
                    end
                    obj.Fill(k) = patch(obj.Axes, segments(k).x, segments(k).y, color, 'EdgeColor', 'none');
                end
            else
                for k = 1:nsegments
                    switch obj.Extend
                        case 'neither'
                            color = cmap(k, :);
                        case 'min'
                            if k == 1
                                color = cmap(1, :);
                            else
                                color = cmap(k-1, :);
                            end
                        case 'max'
                            if k == nsegments
                                color = cmap(end, :);
                            else
                                color = cmap(k, :);
                            end
                        case 'both'
                            if k == 1
                                color = cmap(1, :);
                            elseif k == nsegments
                                color = cmap(end, :);
                            else
                                color = cmap(k-1, :);
                            end
                    end
                    obj.Fill(k).XData = segments(k).x;
                    obj.Fill(k).YData = segments(k).y;
                    obj.Fill(k).FaceColor = color;
                end
            end
        end

        function createTicks(obj)
            [~, limits, nlevels] = obj.getColorData;
            if strcmp(obj.Scale,'linear')
                if isempty(obj.NTicks)
                    ax = axes('Visible','off');
                    if strcmp(obj.Orientation,'vertical')
                        ax.YLim = limits;
                        ticks = ax.YTick;
                    else
                        ax.XLim = limits;
                        ticks = ax.XTick;
                    end
                    delete(ax)
                else
                    ticks = linspace(limits(1), limits(2), obj.NTicks);
                end
                nticks = length(ticks);
                index = round(linspace(0,nlevels,nticks));
                positions = index/nlevels;
            elseif strcmp(obj.Scale,'log')
                realLimits = obj.Limits;
                linscale = [1e-10, .001, .01, .025, .05, .1, .5, 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192]';
                idx = linscale >= realLimits(1) & linscale <= realLimits(2);
                ticks = linscale(idx);
                positions = (log10(ticks)-log10(realLimits(1)))/diff(log10(realLimits));
            else
                error('Scale must be ''linear'' or ''log''.')
            end
            switch obj.Extend
                case 'neither'
                    pmin = 0;
                    pmax = 1;
                case 'min'
                    pmin = obj.ExtendLength;
                    pmax = 1;
                case 'max'
                    pmin = 0;
                    pmax = 1-obj.ExtendLength;
                case 'both'
                    pmin = obj.ExtendLength;
                    pmax = 1-obj.ExtendLength;
            end
            positions = pmin + positions*(pmax-pmin);
            if strcmp(obj.Scale,'linear')
                ticks = limits(1) + positions*diff(limits);
            end
            labels = compose('%.2g',ticks);
            delete(obj.TickLabels(isvalid(obj.TickLabels)))
            obj.TickLabels = matlab.graphics.primitive.Text.empty;
            delete(obj.Ticks(isvalid(obj.Ticks)))
            obj.Ticks = matlab.graphics.primitive.Line.empty;
            obj.Axes.XColor = 'none';
            obj.Axes.YColor = 'none';
            switch obj.Orientation
                case 'vertical'
                    if strcmp(obj.Location,'westoutside')
                        xTick = [0 -obj.TickLength];
                        xLabel = -obj.TickOffset;
                        hAlign = 'right';
                    else
                        xTick = [1 1+obj.TickLength];
                        xLabel = 1+obj.TickOffset;
                        hAlign = 'left';
                    end
                    for k = 1:length(positions)
                        obj.Ticks(end+1) = line(obj.Axes,xTick, [positions(k) positions(k)],...
                            'Color',obj.EdgeColor,'LineWidth',obj.LineWidth,'Clipping','off');
                    end
                    if strcmp(obj.TickLocation,'edges')
                        for k = 1:length(positions)
                            obj.TickLabels(k) = text(obj.Axes,xLabel,positions(k)+0.005,labels(k),...
                                'HorizontalAlignment',hAlign,'VerticalAlignment','middle',...
                                'Color','k','Clipping','off');
                        end
                    else
                        centers = (positions(1:end-1) + positions(2:end)) / 2;
                        centerLabels = labels(2:end);
                        for k = 1:length(centers)
                            obj.TickLabels(k) = text(obj.Axes,xLabel,centers(k),centerLabels(k),...
                                'HorizontalAlignment',hAlign,'VerticalAlignment','middle',...
                                'Color','k','Clipping','off');
                        end
                    end

                case 'horizontal'
                    if strcmp(obj.Location,'northoutside')
                        yTick = [1 1+obj.TickLength];
                        yLabel = 1+obj.TickOffset;
                        vAlign = 'bottom';
                    else
                        yTick = [0 -obj.TickLength];
                        yLabel = -obj.TickOffset;
                        vAlign = 'top';
                    end
                    for k = 1:length(positions)
                        obj.Ticks(end+1) = line(obj.Axes,[positions(k) positions(k)],...
                            yTick, 'Color',obj.EdgeColor,'LineWidth',obj.LineWidth,'Clipping','off');
                    end
                    if strcmp(obj.TickLocation,'edges')
                        for k = 1:length(positions)
                            obj.TickLabels(k) = text(obj.Axes,positions(k),yLabel,labels(k),...
                                'HorizontalAlignment','center','VerticalAlignment',vAlign,...
                                'Color','k','Clipping','off');
                        end
                    else
                        centers = (positions(1:end-1) + positions(2:end)) / 2;
                        centerLabels = labels(2:end);
                        for k = 1:length(centers)
                            obj.TickLabels(k) = text(obj.Axes,centers(k),yLabel,centerLabels(k),...
                                'HorizontalAlignment','center','VerticalAlignment',vAlign,...
                                'Color','k','Clipping','off');
                        end
                    end
            end
        end

        function updateAxes(obj)
            p = obj.ParentPosition;
            gap = 0.03;
            sideGap = 0.06;
            switch obj.Location
                case 'eastoutside'
                    width = 0.03;
                    labelGap = 0.01*~isempty(obj.ColorbarLabel);
                    obj.Parent.Position = [p(1), p(2), p(3)-gap-width-labelGap, p(4)];
                    obj.Axes.Position = [p(1)+p(3)-width-labelGap, p(2), width, p(4)];
                case 'westoutside'
                    width = 0.03;
                    labelGap = 0.01*~isempty(obj.ColorbarLabel);
                    obj.Parent.Position = [p(1)+sideGap+width+labelGap, p(2), p(3)-sideGap-width-labelGap, p(4)];
                    obj.Axes.Position = [p(1), p(2), width, p(4)];
                case 'northoutside'
                    height = 0.03;
                    labelGap = 0.025*~isempty(obj.ColorbarLabel);
                    obj.Parent.Position = [p(1), p(2), p(3), p(4)-height-gap-labelGap];
                    obj.Axes.Position = [p(1), p(2)+p(4)-height, p(3), height];
                case 'southoutside'
                    height = 0.03;
                    labelGap = 0.025*~isempty(obj.ColorbarLabel);
                    obj.Parent.Position = [p(1), p(2)+sideGap+height+labelGap, p(3), p(4)-sideGap-height-labelGap];
                    obj.Axes.Position = [p(1), p(2), p(3), height];
            end
        end

        function createLabel(obj)
            delete(obj.Label(isvalid(obj.Label)))
            obj.Label = matlab.graphics.primitive.Text.empty;
            if isempty(obj.ColorbarLabel)
                return
            end
            switch obj.Orientation
                case 'vertical'
                    offset = obj.ColorbarLabelOffset(1);
                    obj.Label = text(obj.Axes,1+offset,0.5,obj.ColorbarLabel,...
                        'Rotation',90, 'HorizontalAlignment','center',...
                        'VerticalAlignment','middle');
                case 'horizontal'
                    offset = obj.ColorbarLabelOffset(2)+0.5;
                    obj.Label = text(obj.Axes,0.5,-offset,obj.ColorbarLabel,...
                        'HorizontalAlignment','center', 'VerticalAlignment','top');
            end
        end
    end
end
