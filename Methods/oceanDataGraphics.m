classdef oceanDataGraphics < handle
    properties (SetAccess = private, Hidden)
        parent
    end

    methods
        function obj = oceanDataGraphics(parent)
            obj.parent = parent;
        end

        % Plot
        function ax = plot(obj,varname,options)
            arguments
                obj
                varname = []
                options.X = []
                options.Y = []
                options.Legend = false
                options.LegendLocation = "eastoutside"
                options.MinorTicks = false
                options.Mode = "normal"
                options.Titles = false
                options.XTicks = "auto"
                options.YLabel = true
                options.YLimits = []
            end

            % Variables
            if isempty(varname)
                varnames = obj.parent.varnames(1);
            elseif ischar(varname) || (isstring(varname) && isscalar(varname))
                if strcmpi(varname,"all")
                    varnames = obj.parent.varnames;
                else
                    varnames = {varname};
                end
            elseif iscell(varname)
                varnames = varname;
            else
                error('Specify a variable name, a cell array of variable names, or "all".')
            end

            % Plot
            ax = gobjects(0);
            for k = 1:numel(varnames)
                if lower(string(options.Mode)) ~= "separate"
                    figure
                end
                axk = obj.plotData(varnames{k},"line",X=options.X,Y=options.Y, ...
                    Mode=options.Mode,ylimits=options.YLimits,Title=options.Titles, ...
                    Legend=options.Legend,LegendLocation=options.LegendLocation,YLabel=options.YLabel);
                ax = [ax; axk(:)];
            end

            % XTicks
            x = obj.parent.timevec;
            if options.XTicks ~= "auto" && isdatetime(x)
                switch lower(options.XTicks)
                    case {"monthly", "month"}
                        ticks = dateshift(x(1),'start','month'):calmonths(1):x(end);
                    case {"quarterly", "quarter"}
                        ticks = dateshift(x(1),'start','quarter'):calmonths(3):x(end);
                    case {"yearly", "year"}
                        ticks = dateshift(x(1),'start','year'):calyears(1):x(end);
                    otherwise
                        error('XTicks must be "auto", "monthly", "quarterly" or "yearly".')
                end
                for k = 1:numel(ax)
                    xticks(ax(k).Parent,ticks)
                end
            end

            if options.MinorTicks
                for k = 1:numel(ax)
                    minorticks(ax(k),'on')
                end
            end

            if nargout == 0
                clear ax
            end
        end

        % Plotbar
        function ax = plotbar(obj,varname,options)
            arguments
                obj
                varname = []
                options.X = []
                options.Y = []
                options.Mode = "normal"
                options.ylimits = []
                options.Titles = false
                options.Legend = false
                options.FaceColor = []
            end
            ax = obj.plotData(varname,"bar",X=options.X,Y=options.Y,Mode=options.Mode, ...
                ylimits=options.ylimits,Title=options.Titles,Legend=options.Legend, ...
                FaceColor=options.FaceColor);
        end

        % Map
        function ax = map(obj,varname,options)
            arguments
                obj
                varname = []
                options.PlotType (1,1) string {mustBeMember(options.PlotType,...
                    ["imagescNaN","pcolor","contourf"])} = "imagescNaN"
                options.Time = []
                options.TimeType (1,1) string {mustBeMember(options.TimeType, ["index", "ymd", "ym", "year"])} = "ymd"
                options.Depth = 1
                options.DateFormat = 'yyyy-MM'
                options.DataScale = "linear"
                options.Titles = true
                options.Land = false
                options.LandColor = '#E8D7B9'
                options.Mask (1,1) logical = false
                options.ROIMask (1,1) logical = false
                options.Bluemarble = false
                options.Levels = []
                options.Shading = 'flat'
                options.Clims = []
                options.AddColorbar = false
            end

            % Time
            if ~isempty(options.Time)
                if options.TimeType == "index"
                    [~,coordNames,coords] = obj.getGraphData(varname);
                    itime = find(strcmp(coordNames,"timevec"),1);
                    if isempty(itime)
                        error("The variable does not contain a time coordinate.")
                    end
                    timevec = coords{itime};
                    if ~isnumeric(options.Time) || ~isvector(options.Time) || ...
                            any(~isfinite(options.Time) | options.Time ~= fix(options.Time)) || ...
                            any(options.Time < 1 | options.Time > numel(timevec))
                        error("Time indices must be valid integer positions in timevec.")
                    end
                    options.Time = timevec(options.Time(1));
                    options.TimeType = [];
                elseif isnumeric(options.Time)
                    if ~isvector(options.Time) || numel(options.Time) > 3 || ...
                            any(~isfinite(options.Time) | options.Time ~= fix(options.Time))
                        error("Time must contain one, two or three integer date components.")
                    end
                    time = [options.Time(:)', ones(1,3-numel(options.Time))];
                    options.Time = datetime(time(1),time(2),time(3));
                    options.TimeType = [];
                end
            end

            if nargout
                ax = obj.drawOne(varname,options.PlotType,options);
            else
                obj.drawOne(varname,options.PlotType,options);
            end
        end

        % quiver
        function [ax, qh] = quiver(obj,varnames,options)
            arguments
                obj
                varnames
                options.Type (1,1) string {mustBeMember(options.Type,["normal","color"])} = "normal"
                options.Time = []
                options.TimeType = []
                options.Depth = 1
                options.AddNewRef = false
                options.PrintRefData (1,1) logical = false
                options.AddToData (1,1) logical = false
                options.MagRef = NaN
                options.Threshold = NaN
                options.ReferenceIndex = []
                options.Color = "k"
                options.Clims = []
                options.AddColorbar = false
                options.DataScale = "linear"
                options.VectorScale = 1
                options.Step = 1
                options.Land (1,1) logical = false
                options.LandColor = '#E5D9C3'
                options.Bluemarble = false
                options.Mask = false
                options.ROIMask (1,1) logical = false
                options.Titles (1,1) logical = true
                options.DateFormat = 'yyyy-MM'
                % Las de color
                options.NTicks (1,1) double {mustBeInteger, mustBePositive} = 11
                options.NColors (1,1) double {mustBeInteger, mustBePositive} = 128
                options.Limits = []
                options.ColorMap = "turbo"
                options.ColorBar (1,1) logical = true
                % Las de bins
                options.Bins = []
                % Las de Ref
                options.RefPosition (1,2) double = []
                options.RefType = "geographic"
                options.RefFontPosition = []
                options.RefOrientation = "horizontal"
                options.RefText (1,1) logical = true
                options.RefBox (1,1) logical = false
            end

            if isstring(varnames)
                varnames = cellstr(varnames);
            end

            if ~iscell(varnames) || ~ismember(numel(varnames),[2, 3])
                error('Specify {u,v} or {ima,u,v} in a cell array.')
            end

            if numel(varnames) == 3
                vectorNames = varnames(2:3);
            else
                vectorNames = varnames;
            end

            [ref,addNewRef] = obj.prepareQuiverReference(vectorNames, ...
                AddNewRef=options.AddNewRef,MagRef=options.MagRef,...
                Threshold=options.Threshold);

            if nargout > 1
                [ax,qh] = obj.drawOne(varnames,"quiver",options);
            elseif nargout == 1
                ax = obj.drawOne(varnames,"quiver",options);
            else
                obj.drawOne(varnames,"quiver",options);
            end
            xlim(obj.parent.cfg.limits.lon)
            ylim(obj.parent.cfg.limits.lat)

            if options.PrintRefData
                disp(ref)
            end

            % addNewRef
            if addNewRef
                if isempty(options.RefPosition)
                    error('Specify RefPosition when AddNewRef is enabled.')
                end
                obj.addQuiverRef(options.RefPosition, PositionType=options.RefType,...
                    FontPosition=options.RefFontPosition, Orientation=options.RefOrientation,...
                    Text=options.RefText, Box=options.RefBox);
            end
        end

        % gridMosaic
        function ax = gridMosaic(obj,varname,options)
            arguments
                obj
                varname = []
                options.MapType (1,1) string {mustBeMember(options.MapType, ["imagesc", "pcolor", "contourf"])} = "imagesc"
                options.Grid = []
                options.Clims = []
                options.Levels = []
                options.DataScale = "linear"
                options.Land = false
                options.AddColorbar (1,1) logical = true
                options.LandColor = '#E5D9C3'
                options.Bluemarble = false
                options.Colormap = []
                options.Shading = "flat"
                options.Titles = true
                options.DateFormat = 'yyyy-MM'
                options.Layer = []
                options.Pivot = []
                options.Depth = []
                options.Time = []
                options.TimeType (1,1) string = "months"
                options.Mask (1,1) logical = false
                options.ROIMask (1,1) logical = false
            end

            if isempty(varname)
                varname = obj.parent.varnames{1};
            end

            %Coords
            [data,coordNames,coords] = obj.getGraphData(varname);
            hasDepth = ~isempty(options.Depth);
            hasTime = ~isempty(options.Time);
            itime = find(strcmp(coordNames,'timevec'),1);
            idepth = find(strcmp(coordNames,'depthvec'),1);
            nTime = 1;
            nDepth = 1;
            if ~isempty(itime)
                nTime = numel(coords{itime});
            end
            if ~isempty(idepth)
                nDepth = numel(coords{idepth});
            end

            % resolveTimeDepth
            if ~isempty(options.Time)
                time = options.Time;
                switch options.TimeType
                    case "year"
                        if isdatetime(time)
                            time = year(time);
                        end
                        if isscalar(time)
                            time = [time; time];
                        end
                        options.Time = [datetime(time(1),1,1); datetime(time(2),12,31)];
                    case "months"
                        if isdatetime(time)
                            if isscalar(time)
                                time = [time; time];
                            end
                            options.Time = [dateshift(time(1), "start", "month"); dateshift(time(2), "end", "month")];
                        elseif isvector(time)
                            if isscalar(time)
                                time = [time; time];
                            end
                            options.Time = [datetime(time(1),1,1); datetime(time(2),12,31)];
                        elseif size(time,2) == 2
                            options.Time = [datetime(time(1,1),time(1,2),1); dateshift(datetime(time(2,1),time(2,2),1), "end", "month")];
                        elseif size(time,2) == 3
                            options.Time = [datetime(time(1,1),time(1,2),time(1,3)); datetime(time(2,1),time(2,2),time(2,3))];
                        end
                end
                options.Time = obj.parent.resolveTimeDepth(coordNames, coords, options.Time, [], "range");
            end
            timeIdx = [];
            depthIdx = [];
            if ndims(data) == 4
                if hasDepth
                    [~,options.Depth] = obj.parent.resolveTimeDepth(coordNames,coords,[],options.Depth);
                end
                if hasDepth && hasTime
                    data = data(:,:,options.Time,options.Depth);
                    timeIdx = repelem(options.Time(:),numel(options.Depth));
                    depthIdx = repmat(options.Depth(:),numel(options.Time),1);
                elseif hasTime
                    data = data(:,:,options.Time,:);
                    timeIdx = repelem(options.Time(:),nDepth);
                    depthIdx = repmat((1:nDepth)',numel(options.Time),1);
                elseif hasDepth
                    data = data(:,:,:,options.Depth);
                    timeIdx = repelem((1:nTime)',numel(options.Depth));
                    depthIdx = repmat(options.Depth(:),nTime,1);
                else
                    data = data(:,:,:,1);
                    timeIdx = (1:nTime)';
                    depthIdx = ones(nTime,1);
                end
                data = reshape(permute(data,[1 2 4 3]),size(data,1),size(data,2),[]);
            elseif ndims(data) == 3
                if hasTime && hasDepth
                    error('Time and Depth cannot be selected simultaneously for 3-D data.')
                elseif strcmp(coordNames{3},'timevec')
                    if hasTime
                        timeIdx = options.Time;
                    else
                        timeIdx = 1:size(data,3);
                    end
                    data = data(:,:,timeIdx);
                    timeIdx = timeIdx(:);
                elseif strcmp(coordNames{3},'depthvec')
                    if hasDepth
                        [~,options.Depth] = obj.parent.resolveTimeDepth(coordNames,coords,[],options.Depth);
                    else
                        options.Depth = 1:size(data,3);
                    end
                    data = data(:,:,options.Depth);
                    depthIdx = options.Depth(:);
                end
            else
                error('gridMosaic requires 3-D or 4-D data.')
            end

            % Layer
            if isempty(options.Layer) && isempty(options.Grid)
                options.Layer = 1:min(12,size(data,3));
            end
            if ~isempty(options.Layer)
                layerIdx = options.Layer;
                data = data(:,:,layerIdx);
            elseif ~isempty(options.Grid)
                nLayers = min(prod(options.Grid),size(data,3));
                layerIdx = 1:nLayers;
                data = data(:,:,layerIdx);
            else
                layerIdx = 1:size(data,3);
            end
            if ~isempty(timeIdx)
                timeIdx = timeIdx(layerIdx);
            end
            if ~isempty(depthIdx)
                depthIdx = depthIdx(layerIdx);
            end
            if options.Bluemarble && ~isempty(itime)
                options.Time = coords{itime}(timeIdx);
            end

            % Titles
            if isequal(options.Titles,true)
                titleParts = strings(numel(layerIdx),1);
                for k = 1:numel(layerIdx)
                    coordTitleNames = {};
                    coordTitleValues = {};
                    if ~isempty(timeIdx)
                        coordTitleNames{end+1} = 'timevec';
                        coordTitleValues{end+1} = coords{itime}(timeIdx(k));
                    end
                    if ~isempty(depthIdx)
                        coordTitleNames{end+1} = 'depthvec';
                        coordTitleValues{end+1} = coords{idepth}(depthIdx(k));
                    end
                    titleParts(k) = obj.getTitle(varname,coordTitleNames,coordTitleValues,options.DateFormat);
                end
                options.Titles = titleParts;
            end

            if ndims(data) ~= 3
                error('gridMosaic requires 3-D data after dimension selection.')
            end

            % Masks
            if options.Mask
                data(repmat(~obj.parent.mask,1,1,size(data,3))) = NaN;
            end
            if options.ROIMask
                data(repmat(~obj.parent.roi.mask,1,1,size(data,3))) = NaN;
            end

            % Map option
            switch lower(string(options.MapType))
                case "imagesc"
                    type = "imagescNaN";
                case "pcolor"
                    type = "pcolor";
                case "contourf"
                    type = "contourf";
            end

            if isempty(varname)
                varIdx = 1;
            elseif isnumeric(varname) && isscalar(varname)
                varIdx = varname;
            else
                varIdx = find(strcmp(obj.parent.varnames,varname),1);
            end
            ax = obj.drawMosaic(data,coords,type,options,[],varIdx);
            if ~nargout
                clear ax
            end
        end

        % shadeAnomaly
        function ax = shadeAnomaly(obj,varname,options)
            arguments
                obj
                varname = []
                options.seriesIndex = []
                options.Titles = true
                options.Mode = 'separate'
                options.thresh = 0
                options.topcolor = []
                options.bottomcolor = []
                options.ylimits = []
                options.XTicks = "auto"
                options.minorticks = false
            end

            if isempty(varname)
                varname = string(obj.parent.varnames(1));
            end

            % X and Y data
            data = obj.parent.(varname);
            if istable(data)
                nrows = height(data);
                coordNames = obj.parent.coords;
                idx = cellfun(@(c)numel(obj.parent.(c)) == nrows,coordNames);
                if ~any(idx)
                    error('Cannot uniquely identify the X coordinate.')
                end
                x = obj.parent.(coordNames{find(idx,1)});
                yNames = data.Properties.VariableNames;
                if isempty(options.seriesIndex)
                    data = data{:,:};
                elseif isnumeric(options.seriesIndex)
                    if any(options.seriesIndex < 1 | options.seriesIndex > width(data) | options.seriesIndex ~= fix(options.seriesIndex))
                        error('Y indices must refer to valid table columns.')
                    end
                    data = data{:,options.seriesIndex};
                else
                    yNamesSelected = cellstr(options.seriesIndex);
                    if ~all(ismember(yNamesSelected,yNames))
                        error('Some Y names do not match table variables.')
                    end
                    data = data{:,yNamesSelected};
                end
                if size(data,1) ~= numel(x)
                    error('The number of data rows must match the X coordinate.')
                end
            else
                [data,~,coords] = obj.getGraphData(varname);
                xidx = find(cellfun(@(c)numel(c) == size(data,1),coords));
                if numel(xidx) ~= 1
                    error('Cannot uniquely identify the X coordinate.')
                end
                x = coords{xidx};
                if ~isempty(options.seriesIndex)
                    data = data(:,options.seriesIndex);
                end
                if isvector(data)
                    data = data(:);
                elseif size(data,2) == numel(x)
                    data = data.';
                elseif size(data,1) ~= numel(x)
                    error('shadeAnomaly requires a series × coordinate variable.')
                end
            end
            args = {'Mode',options.Mode,'thresh',options.thresh,'ylimits',options.ylimits};
            if ~isempty(options.topcolor)
                args = [args {'topcolor',options.topcolor}];
            end
            if ~isempty(options.bottomcolor)
                args = [args {'bottomcolor',options.bottomcolor}];
            end

            ax = shadeAnomaly(x,data,args{:});

            % Titles
            if isequal(options.Titles,true)
                if isprop(obj.parent,'places')
                    titles = string(obj.parent.places(:));
                else
                    titles = [];
                end
            elseif ~isequal(options.Titles,false)
                titles = string(options.Titles(:));
            else
                titles = [];
            end
            if ~isempty(titles)
                if ~isempty(options.seriesIndex)
                    titles = titles(options.seriesIndex);
                end
                ax = ax(:);
                if numel(titles) ~= numel(ax)
                    error('The number of titles must match the number of axes.')
                end
                for k = 1:numel(ax)
                    title(ax(k).Parent,titles(k))
                end
            end

            % Axes
            if islogical(options.XTicks)
                error('XTicks must be "auto", "monthly", "quarterly" or "yearly".')
            end
            if options.XTicks ~= "auto" && isdatetime(x)
                switch lower(options.XTicks)
                    case {"monthly", "month"}
                        ticks = dateshift(x(1),'start','month'):calmonths(1):x(end);
                        tickLabels = string(ticks,'yyyyMM');
                    case {"quarterly", "quarter"}
                        ticks = dateshift(x(1),'start','quarter'):calmonths(3):x(end);
                        tickLabels = compose('%dQ%d',year(ticks),quarter(ticks));
                    case {"yearly", "year"}
                        ticks = dateshift(x(1),'start','year'):calyears(1):x(end);
                        tickLabels = string(ticks,'yyyy');
                    otherwise
                        error('XTicks must be "auto", "monthly", "quarterly" or "yearly".')
                end
            end
            ax = ax(:);
            for k = 1:numel(ax)
                axisHandle = ax(k).Parent;
                if options.XTicks ~= "auto" && isdatetime(x)
                    axisHandle.XTick = ticks;
                    axisHandle.XTickLabel = tickLabels;
                end
                axisHandle.XMinorTick = options.minorticks;
                if options.Mode == "tiled" && k < numel(ax)
                    axisHandle.XTickLabel = [];
                end
            end

            if ~nargout
                clear("ax")
            end
        end

        % quiverSeries
        function ax = quiverSeries(obj, varargin)
            if ischar(varargin{1}) || (isstring(varargin{1}) && isscalar(varargin{1}))
                sourceName = char(varargin{1});
                source = obj.parent.(sourceName);
                varnames = varargin{2};
                varargin(1:2) = [];
                isTable = istable(source);
            else
                source = obj.parent;
                varnames = varargin{1};
                varargin(1) = [];
                isTable = false;
            end

            p = inputParser;
            addParameter(p, 'X', []);
            addParameter(p, 'Y', []);
            addParameter(p, 'Mode', "normal");
            addParameter(p, 'Orientation', "vertical");
            addParameter(p, 'Step', 1);
            addParameter(p, 'VectorScale', NaN);
            addParameter(p, 'Color', []);
            addParameter(p, 'LineWidth', 0.5);
            addParameter(p, 'MaxHeadSize', 0.5);
            parse(p, varargin{:});
            options = p.Results;

            if isstring(varnames)
                varnames = cellstr(varnames);
            end
            if ~iscell(varnames) || numel(varnames) ~= 2
                error('Specify two variable names in a cell array: {u,v}.')
            end
            if isempty(options.X) || isempty(options.Y)
                error('X and Y are required.')
            end

            if isTable
                u = source.(varnames{1});
                v = source.(varnames{2});
                if ischar(options.X) || (isstring(options.X) && isscalar(options.X))
                    x = source.(char(options.X));
                else
                    x = options.X;
                end
                if ischar(options.Y) || (isstring(options.Y) && isscalar(options.Y))
                    y = source.(char(options.Y));
                else
                    y = options.Y;
                end
            else
                [u, coordNames, coords] = obj.getGraphData(varnames{1});
                [v, coordNamesV] = obj.getGraphData(varnames{2});
                if ~isequal(coordNames, coordNamesV) || ~isequal(size(u), size(v))
                    error('The u and v components must have matching dimensions and coordinates.')
                end
                if ischar(options.X) || (isstring(options.X) && isscalar(options.X))
                    idx = find(strcmp(coordNames, char(options.X)), 1);
                    if isempty(idx)
                        error('X must match a coordinate name associated with the vector components.')
                    end
                    x = coords{idx};
                else
                    x = options.X;
                end
                if ischar(options.Y) || (isstring(options.Y) && isscalar(options.Y))
                    idx = find(strcmp(coordNames, char(options.Y)), 1);
                    if isempty(idx)
                        error('Y must match a coordinate name associated with the vector components.')
                    end
                    y = coords{idx};
                else
                    y = options.Y;
                end
            end

            if ~isequal(size(u), size(v)) || ~ismatrix(u) || ~ismatrix(v)
                error('u and v must be matching 2-D arrays.')
            end
            args = {'Mode', options.Mode, 'Orientation', options.Orientation, ...
                'Step', options.Step, 'Scale', options.VectorScale, 'Color', options.Color, ...
                'LineWidth', options.LineWidth, 'MaxHeadSize', options.MaxHeadSize};
            ax = quiverSeries(x, y, u, v, args{:});
        end

        % addQuiverRef
        function addQuiverRef(obj,position,options)
            arguments
                obj
                position (1,2) double
                options.PositionType = "geographic"
                options.FontPosition = []
                options.Orientation = "horizontal"
                options.Text (1,1) logical = true
                options.Box (1,1) logical = false
            end

            if ~isprop(obj.parent,'quiverRef') || isempty(obj.parent.quiverRef)
                error('Calculate a reference vector with quiver first.')
            end
            ref = obj.parent.quiverRef;

            if isempty(ref.VectorScale)
                error('An explicit Scale is required to match the reference vector.')
            end

            X = ref.X;
            Y = ref.Y;
            switch lower(string(options.PositionType))
                case "index"
                    if any(~isfinite(position)) || any(position ~= fix(position)) || ...
                            position(1) < 1 || position(1) > size(X,1) || ...
                            position(2) < 1 || position(2) > size(X,2)
                        error('Position must contain valid [row column] indices.')
                    end
                    idx = sub2ind(size(X),position(1),position(2));
                case "geographic"
                    [~,~,idx] = llToIndex(Y(:,1),X(1,:),position(1),position(2));
                    if isempty(idx) || ~isscalar(idx) || ~isfinite(idx) || idx < 1 || idx > numel(X)
                        error('The geographic position does not correspond to a valid grid index.')
                    end
                otherwise
                    error('PositionType must be "index" or "geographic".')
            end
            if ~isempty(options.FontPosition)
                switch lower(string(options.PositionType))
                    case "index"
                        if any(~isfinite(options.FontPosition)) || ...
                                any(options.FontPosition ~= fix(options.FontPosition)) || ...
                                options.FontPosition(1) < 1 || options.FontPosition(1) > size(X,1) || ...
                                options.FontPosition(2) < 1 || options.FontPosition(2) > size(X,2)
                            error('FontPosition must contain valid [row column] indices.')
                        end
                        fontIdx = sub2ind(size(X),options.FontPosition(1),options.FontPosition(2));
                        xText = X(fontIdx);
                        yText = Y(fontIdx);
                    case "geographic"
                        if any(~isfinite(options.FontPosition))
                            error('FontPosition must contain finite [latitude longitude] coordinates.')
                        end
                        xText = options.FontPosition(2);
                        yText = options.FontPosition(1);
                end
            end
            Xref = X;
            Yref = Y;
            uRef = zeros(size(X));
            vRef = zeros(size(Y));
            switch lower(string(options.Orientation))
                case "horizontal"
                    uRef(idx) = ref.MagRef * ref.Scale;
                    vRef(idx) = 0;
                case "vertical"
                    uRef(idx) = 0;
                    vRef(idx) = ref.MagRef * ref.Scale;
                otherwise
                    error('Orientation must be "horizontal" or "vertical".')
            end
            ax = gca;
            nextPlot = ax.NextPlot;
            hold(ax,'on')
            yl = ylim(ax);
            offset = 0.01 * diff(yl);
            if isempty(options.FontPosition) && options.Box
                xText = X(idx);
                yText = Y(idx) + offset;
            end
            textStr = "";
            if options.Text
                idxVar = strcmp(obj.parent.cfg.varnames,ref.varnames{1});
                units = obj.parent.cfg.units{idxVar};
                textStr = string(ref.MagRef) + " " + string(units);
            end
            hText = [];
            if options.Box
                Yref(idx) = Yref(idx) + 0.001 * diff(ylim(ax));
            end
            obj.removeRef()
            h = quiver(ax,Xref,Yref,uRef,vRef,0,'Color',ref.Color,'MaxHeadSize',inf);
            if isempty(options.FontPosition)
                xText = X(idx) + 0.5 * abs(uRef(idx));
                yText = Y(idx) + offset;
            end
            if options.Text
                if options.Box
                    hText = text(ax,xText,yText,textStr,'HorizontalAlignment','center',...
                        'Margin',4,'VerticalAlignment','bottom',...
                        'BackgroundColor','w','EdgeColor','none');
                else
                    hText = text(ax,xText,yText,textStr,'HorizontalAlignment','center',...
                        'VerticalAlignment','bottom');
                end
            end

            if ~isprop(obj.parent,'quiverRefHandles')
                obj.parent.addprop('quiverRefHandles');
            end
            obj.parent.quiverRefHandles = struct('Arrow',h,'Text',hText);
            ax.NextPlot = nextPlot;
        end

        % quiverMosaic
        function ax = quiverMosaic(obj,varnames,options)
            arguments
                obj
                varnames
                options.Grid = []
                options.Layer = []
                options.Time = []
                options.TimeType = []
                options.Depth = []
                options.Type (1,1) string {mustBeMember(options.Type,["normal","color"])} = "normal"
                options.BackgroundType (1,1) string {mustBeMember(options.BackgroundType, ...
                    ["imagescNaN","pcolor"])} = "imagescNaN"
                options.Clims = []
                options.DataScale = "linear"
                options.VectorScale = 1
                options.Step = 1
                options.Color = "k"
                options.AddColorbar (1,1) logical = true
                options.Land (1,1) logical = false
                options.LandColor = '#E5D9C3'
                options.Bluemarble = false
                options.Colormap = []
                options.VectorColor = "turbo"
                options.Titles = true
                options.DateFormat = 'yyyy-MM'
                options.AddNewRef = false
                options.PrintRefData (1,1) logical = false
                options.MagRef = NaN
                options.Threshold = NaN
                options.ReferenceIndex = []
                options.Mask (1,1) logical = false
                options.ROIMask (1,1) logical = false
                options.NTicks (1,1) double {mustBeInteger,mustBePositive} = 11
                options.NColors (1,1) double {mustBeInteger,mustBePositive} = 128
                options.Limits = []
                options.Bins = []
                options.Pivot = []
            end

            % Validate input
            if isstring(varnames)
                varnames = cellstr(varnames);
            end
            if ~iscell(varnames) || ~ismember(numel(varnames),[2, 3])
                error('Specify {u,v} or {ima,u,v} in a cell array.')
            end
            hasBackground = numel(varnames) == 3;
            if hasBackground
                backgroundName = varnames{1};
                vectorNames = varnames(2:3);
            else
                vectorNames = varnames;
            end

            % NewRef
            [ref,addNewRef] = obj.prepareQuiverReference(vectorNames,...
                AddNewRef=options.AddNewRef,MagRef=options.MagRef,...
                Threshold=options.Threshold);
            if options.PrintRefData
                disp(ref)
            end

            % Read vector components
            [u,coordNames,coords] = obj.getGraphData(vectorNames{1});
            [v,coordNamesV] = obj.getGraphData(vectorNames{2});
            if ~isequal(coordNames,coordNamesV) || ~isequal(size(u),size(v))
                error('The u and v components must have matching dimensions and coordinates.')
            end

            % Read background
            if hasBackground
                [ima,imaCoordNames,imaCoords] = obj.getGraphData(backgroundName);
                if ismatrix(ima)
                    if ~isequal(imaCoordNames,coordNames(1:2)) || ...
                            ~isequal(imaCoords,coords(1:2)) || ...
                            ~isequal(size(ima),size(u,[1 2]))
                        error('The background and vector components must have matching horizontal dimensions and coordinates.')
                    end
                elseif ndims(ima) == 3
                    isTimeBackground = isequal(imaCoordNames,coordNames(1:3)) && ...
                        isequal(imaCoords,coords(1:3)) && ...
                        isequal(size(ima),size(u,[1 2 3]));
                    isDepthBackground = ndims(u) == 4 && ...
                        isequal(imaCoordNames,coordNames([1 2 4])) && ...
                        isequal(imaCoords,coords([1 2 4])) && ...
                        isequal(size(ima),size(u,[1 2 4]));
                    if ~isTimeBackground && ~isDepthBackground
                        error('A 3-D background must match the horizontal and time or depth dimensions and coordinates of the vector components.')
                    end
                else
                    error('The background must be a 2-D or 3-D matrix.')
                end
                backgroundType = options.BackgroundType;
            else
                ima = [];
                backgroundType = "";
            end

            % Select layers
            hasDepth = ~isempty(options.Depth);
            hasTime = ~isempty(options.Time);
            itime = find(strcmp(coordNames,'timevec'),1);
            idepth = find(strcmp(coordNames,'depthvec'),1);
            timeIdx = [];
            depthIdx = [];

            if ndims(u) == 4
                nTime = numel(coords{itime});
                nDepth = numel(coords{idepth});
                if hasDepth
                    [~,options.Depth] = obj.parent.resolveTimeDepth(coordNames,coords,[],options.Depth);
                end
                if hasTime
                    options.Time = obj.parent.resolveTimeDepth(coordNames,coords,options.Time,[],options.TimeType);
                end
                if hasDepth && hasTime
                    u = u(:,:,options.Time,options.Depth);
                    v = v(:,:,options.Time,options.Depth);
                    timeIdx = repelem(options.Time(:),numel(options.Depth));
                    depthIdx = repmat(options.Depth(:),numel(options.Time),1);
                elseif hasTime
                    u = u(:,:,options.Time,:);
                    v = v(:,:,options.Time,:);
                    timeIdx = repelem(options.Time(:),nDepth);
                    depthIdx = repmat((1:nDepth)',numel(options.Time),1);
                elseif hasDepth
                    u = u(:,:,:,options.Depth);
                    v = v(:,:,:,options.Depth);
                    timeIdx = repelem((1:nTime)',numel(options.Depth));
                    depthIdx = repmat(options.Depth(:),nTime,1);
                else
                    u = u(:,:,:,1);
                    v = v(:,:,:,1);
                    timeIdx = (1:nTime)';
                    depthIdx = ones(nTime,1);
                end
                u = reshape(permute(u,[1 2 4 3]),size(u,1),size(u,2),[]);
                v = reshape(permute(v,[1 2 4 3]),size(v,1),size(v,2),[]);
            elseif ndims(u) == 3
                if hasTime && hasDepth
                    error('Time and Depth cannot be selected simultaneously for 3-D data.')
                elseif strcmp(coordNames{3},'timevec')
                    if hasTime
                        options.Time = obj.parent.resolveTimeDepth(coordNames,coords,options.Time,[],options.TimeType);
                    else
                        options.Time = 1:size(u,3);
                    end
                    u = u(:,:,options.Time);
                    v = v(:,:,options.Time);
                    timeIdx = options.Time(:);
                elseif strcmp(coordNames{3},'depthvec')
                    if hasDepth
                        [~,options.Depth] = obj.parent.resolveTimeDepth(coordNames,coords,[],options.Depth);
                    else
                        options.Depth = 1:size(u,3);
                    end
                    u = u(:,:,options.Depth);
                    v = v(:,:,options.Depth);
                    depthIdx = options.Depth(:);
                else
                    error('The third dimension must correspond to timevec or depthvec.')
                end
            elseif ~ismatrix(u)
                error('Vector components must be 2-D, 3-D, or 4-D.')
            end

            % Layers
            if isempty(options.Layer) && isempty(options.Grid)
                options.Layer = 1:min(12,size(u,3));
            end
            if ~isempty(options.Layer)
                layerIdx = options.Layer;
                u = u(:,:,layerIdx);
                v = v(:,:,layerIdx);
            elseif ~isempty(options.Grid)
                nLayers = min(prod(options.Grid),size(u,3));
                layerIdx = 1:nLayers;
                u = u(:,:,layerIdx);
                v = v(:,:,layerIdx);
            else
                layerIdx = 1:size(u,3);
            end

            % Time Depth
            if ~isempty(timeIdx)
                timeIdx = timeIdx(layerIdx);
            end
            if ~isempty(depthIdx)
                depthIdx = depthIdx(layerIdx);
            end

            % Bluemarble
            if options.Bluemarble && ~isempty(itime)
                options.Time = coords{itime}(timeIdx);
            end

            % Select background layers
            if hasBackground
                if ndims(ima) == 3
                    if strcmp(imaCoordNames{3},'timevec')
                        ima = ima(:,:,timeIdx);
                    elseif strcmp(imaCoordNames{3},'depthvec')
                        ima = ima(:,:,depthIdx);
                    end
                end
                if ismatrix(ima)
                    ima = repmat(ima,1,1,numel(layerIdx));
                end
            end

            % Generate titles
            if isequal(options.Titles,true)
                titleParts = strings(numel(layerIdx),1);
                for k = 1:numel(layerIdx)
                    coordTitleNames = {};
                    coordTitleValues = {};
                    if ~isempty(timeIdx)
                        coordTitleNames{end+1} = 'timevec';
                        coordTitleValues{end+1} = coords{itime}(timeIdx(k));
                    end
                    if ~isempty(depthIdx)
                        coordTitleNames{end+1} = 'depthvec';
                        coordTitleValues{end+1} = coords{idepth}(depthIdx(k));
                    end
                    titleParts(k) = obj.getTitle(vectorNames{1},coordTitleNames,coordTitleValues,options.DateFormat);
                end
                options.Titles = titleParts;
            end

            % Prepare vector data
            uLayers = u;
            vLayers = v;
            if hasBackground
                imaLayers = ima;
            end

            % Colorbar
            if ~hasBackground && options.Type == "normal"
                options.AddColorbar = false;
            end
            % Draw mosaic
            varIdx = find(strcmp(obj.parent.cfg.varnames,varnames{1}),1);
            if hasBackground
                ax = obj.drawMosaic(imaLayers,coords,backgroundType,options,[],varIdx);
                vectorOptions = options;
                vectorOptions.ColorMap = options.VectorColor;
                vectorOptions.ColorBar = false;
                vectorOptions.AddColorbar = false;
                vectorOptions.Titles = false;
                vectorType = "quiver";
                for k = 1:numel(ax)
                    axes(ax(k))
                    hold on
                    obj.drawOne({uLayers(:,:,k),vLayers(:,:,k)},vectorType,vectorOptions);
                    hold off
                end
            else
                ax = obj.drawMosaic([],coords,"",options,{uLayers,vLayers},varIdx);
            end

            if ~nargout
                clear ax
            end
        end

        % Hovmoller
function ax = hovmoller(obj,varname,options)
    arguments
        obj
        varname
        options.points = []
        options.Dims double = []
        options.Depth = []
        options.Time = []
        options.Colormap = turbo
        options.GeoLimits (1,2) double = [-Inf,Inf]
        options.Levels double = 64
        options.Lines (1,1) logical = false
        options.DrawPoints (1,1) string {mustBeMember(options.DrawPoints,["none","start","end","middle","all","extremes"])} = "none"
    end

    if isempty(options.points) && ~isfield(obj.parent.roi,'points')
        error("Hovmoller requires points to define the transect.")
    end
    [data,coordNames,coords] = obj.getGraphData(varname);
    if isempty(options.Dims)
        options.Dims = [1,ndims(data)];
    end
    if numel(options.Dims) ~= 2 || any(options.Dims < 1 | options.Dims > ndims(data)) || options.Dims(1) == options.Dims(2)
        error('Dims must specify two distinct valid dimensions.')
    end

    % Points
    points = options.points;
    if isempty(points) && isprop(obj.parent,'roi') && isstruct(obj.parent.roi) && isfield(obj.parent.roi,'points')
        points = obj.parent.roi.points;
    end
    if istable(points)
        if ~all(ismember({'lats','lons'},points.Properties.VariableNames))
            error('Points table must contain variables named lats and lons.')
        end
        points = [points.lats,points.lons];
    elseif iscell(points) && numel(points) == 2
        latPoints = points{1}(:);
        lonPoints = points{2}(:);
        if numel(latPoints) ~= numel(lonPoints)
            error('Latitude and longitude vectors must have the same number of elements.')
        end
        points = [latPoints,lonPoints];
    elseif ~isempty(points) && (~isnumeric(points) || ~ismatrix(points) || size(points,2) ~= 2)
        error('Points must be an N-by-2 numeric matrix, a table with lats and lons, or a two-element cell array of latitude and longitude vectors.')
    end
    if isempty(points)
        points = zeros(0,2);
    end
    if ~isnumeric(points) || size(points,2) ~= 2 || any(~isfinite(points(:)))
        error('Point coordinates must be finite numeric values arranged in two columns: latitude and longitude.')
    end

    % Geographic limits
    coordNames = string(coordNames);
    latIdx = find(ismember(lower(coordNames),["latvec","latitude","lat"]));
    lonIdx = find(ismember(lower(coordNames),["lonvec","longitude","lon"]));
    geoIdx = intersect(options.Dims,[latIdx,lonIdx]);

    if any(isfinite(options.GeoLimits))
        if numel(geoIdx) ~= 1
            error('GeoLimits requires exactly one geographic dimension (latitude or longitude) in Dims.')
        end
        dimIdx = geoIdx;
        coord = coords{dimIdx}(:);
        keep = coord >= options.GeoLimits(1) & coord <= options.GeoLimits(2);
        if ~any(keep)
            error('GeoLimits do not include any grid coordinates.')
        end
        dataIdx = repmat({':'},1,ndims(data));
        dataIdx{dimIdx} = find(keep);
        data = data(dataIdx{:});
        coords{dimIdx} = coord(keep);
        if ismember(dimIdx,latIdx)
            points = points(points(:,1) >= options.GeoLimits(1) & points(:,1) <= options.GeoLimits(2),:);
        else
            points = points(points(:,2) >= options.GeoLimits(1) & points(:,2) <= options.GeoLimits(2),:);
        end
        if isempty(points) && options.DrawPoints ~= "none"
            warning('No points remain within GeoLimits; DrawPoints will be skipped.')
        end
    end

    % Time and depth selection
    timeIdx = find(strcmpi(coordNames,'timevec'));
    if ~isempty(timeIdx)
        coords{timeIdx} = datenum(coords{timeIdx});
    end
    [timeIdx,depthIdx] = obj.parent.resolveTimeDepth(cellstr(coordNames),coords,options.Time,options.Depth);
    args = {'Dims',options.Dims};
    if ~isempty(options.Depth)
        args = [args {'Depth',depthIdx}];
    end
    if ~isempty(options.Time)
        args = [args {'Time',timeIdx}];
    end

    % Figure
    tiledlayout(1,1,'TileSpacing','none','Padding','compact');
    nexttile
    [hovdata,ycoords,xcoords] = hovmollerData(data,coords,points,args{:});
    [~,h] = contourf(xcoords,ycoords,hovdata,options.Levels);
    if ~options.Lines
        h.LineColor = 'none';
    end
    levels = h.LevelList;
    ncolors = numel(levels) - 1;
    cmap = options.Colormap;
    if size(cmap,1) ~= ncolors
        colormap(interp1(linspace(0,1,size(cmap,1)),cmap,linspace(0,1,ncolors)));
    end
    clim([levels(1),levels(end)]);
    cb = colorbar;
    cb.Limits = [levels(1),levels(end)];
    if isempty(options.Levels) || isscalar(options.Levels)
        cb.Ticks = linspace(levels(1),levels(end),10);
    else
        cb.Ticks = options.Levels;
    end
    cb.TickLabels = compose('%.1f',cb.Ticks);
    cb.Label.String = obj.parent.cfg.units;
    ax = gca;

    % Draw points
    if options.DrawPoints ~= "none" && ~isempty(points)
        xTicks = ax.XTick;
        switch options.DrawPoints
            case "start"
                xPoints = xTicks(1);
            case "end"
                xPoints = xTicks(end);
            case "middle"
                xPoints = xTicks(round((numel(xTicks)+1)/2));
            case "all"
                xPoints = xTicks;
            case "extremes"
                xPoints = xTicks([1,round((numel(xTicks)+1)/2),end]);
        end
        pointDim = options.Dims(1);
        if ismember(pointDim,latIdx)
            pointValues = points(:,1);
        elseif ismember(pointDim,lonIdx)
            pointValues = points(:,2);
        else
            pointValues = [];
        end
        if ~isempty(pointValues)
            holdState = ishold(ax);
            hold(ax,'on');
            plot(ax,repelem(xPoints(:)',numel(pointValues),1),repmat(pointValues,1,numel(xPoints)),'.k');
            if ~holdState
                hold(ax,'off');
            end
        end
    end

    datetick('keeplimits','keepticks')
    if nargout == 0
        clear ax
    end
end

    end

    methods (Access = private)

        % Prepare quiver reference
        function [ref,addNewRef] = prepareQuiverReference(obj,varnames,options)
            arguments
                obj
                varnames (1,2) cell
                options.AddNewRef = false
                options.MagRef = NaN
                options.Threshold = NaN
            end

            if islogical(options.AddNewRef) && isscalar(options.AddNewRef)
                addNewRef = options.AddNewRef;
                method = "max";
            elseif isnumeric(options.AddNewRef) && isscalar(options.AddNewRef) && ...
                    isfinite(options.AddNewRef) && options.AddNewRef > 0
                addNewRef = true;
                method = "manual";
                options.MagRef = options.AddNewRef;
            else
                addNewRef = true;
                method = lower(string(options.AddNewRef));
                if ~ismember(method,["max","mean","median","percentile","manual"])
                    error('AddNewRef must be false, true, a positive numeric value, "max", "mean", "median", "percentile", or "manual".')
                end
            end

            obj.referenceVector(varnames,Method=method,...
                Threshold=options.Threshold,MagRef=options.MagRef);
            ref = obj.parent.quiverRef;

            if addNewRef && ~isempty(ref.idx)
                u = obj.parent.(varnames{1});
                v = obj.parent.(varnames{2});
                u(ref.idx) = ref.u;
                v(ref.idx) = ref.v;
                obj.parent.(varnames{1}) = u;
                obj.parent.(varnames{2}) = v;
            end
        end
        % Plot data
        function ax = plotData(obj,varname,type,options)
            arguments
                obj
                varname = []
                type (1,1) string {mustBeMember(type,["line","bar"])} = "line"
                options.X = []
                options.Y = []
                options.FaceColor = []
                options.Legend = false
                options.LegendLocation = "eastoutside"
                options.Mode = "normal"
                options.Titles = false
                options.YLimits = []
                options.YLabel = true
            end

            % Variable
            if isempty(varname)
                varname = obj.parent.varnames{1};
            elseif iscell(varname)
                if numel(varname) ~= 1
                    error('Only one variable can be plotted.')
                end
                varname = varname{1};
            end
            varname = char(varname);
            source = obj.parent.(varname);
            if ~istable(source)
                error('The variable must be a table.')
            end

            % X coordinate
            if isempty(options.X)
                coordNames = obj.parent.coords;
                idx = cellfun(@(c)numel(obj.parent.(c)) == height(source),coordNames);
                matches = coordNames(idx);
                if isempty(matches)
                    error('Cannot identify the X coordinate.')
                elseif numel(matches) > 1
                    error('Multiple coordinates match the table height. Specify X.')
                end
                x = obj.parent.(matches{1});
            elseif ischar(options.X) || (isstring(options.X) && isscalar(options.X))
                xName = char(options.X);
                if ~isprop(obj.parent,xName)
                    error('X must be a valid coordinate name or a vector.')
                end
                x = obj.parent.(xName);
            else
                x = options.X;
            end
            if numel(x) ~= height(source)
                error('The number of X values must match the table height.')
            end
            x = x(:);

            % Y selection
            yNames = source.Properties.VariableNames;
            if isempty(options.Y)
                yNamesSelected = yNames;
            elseif isnumeric(options.Y)
                yIdx = options.Y;
                if any(yIdx < 1 | yIdx > width(source) | yIdx ~= fix(yIdx))
                    error('Y indices must refer to valid table columns.')
                end
                yNamesSelected = yNames(yIdx);
            else
                yNamesSelected = cellstr(string(options.Y));
                if ~all(ismember(yNamesSelected,yNames))
                    error('Some Y names do not match table variables.')
                end
            end
            data = source(:,yNamesSelected);
            n = width(data);

            % Legend
            legendLabels = strings(0,1);
            if islogical(options.Legend) && isscalar(options.Legend)
                if options.Legend
                    if isprop(obj.parent,'roi') && isfield(obj.parent.roi,'places')
                        places = string(obj.parent.roi.places);
                    else
                        places = strings(0,1);
                    end
                    if numel(places) == n
                        legendLabels = places(:);
                    else
                        legendLabels = string(yNamesSelected);
                    end
                end
            else
                legendLabels = string(options.Legend);
            end
            if ~isempty(legendLabels) && numel(legendLabels) ~= n
                error('Legend must contain one label per data series.')
            end

            % Title
            if isequal(options.Titles,true)
                titleText = obj.getTitle(varname,{},{});
            elseif isempty(options.Titles) || isequal(options.Titles,false)
                titleText = "";
            else
                titleText = string(options.Titles);
            end
            if numel(titleText) > 1 && numel(titleText) ~= n
                error('The number of titles must match the number of plotted series.')
            end

            % Mode
            mode = lower(string(options.Mode));
            if type == "line"
                validModes = ["normal","tiled","separate"];
            else
                validModes = ["normal","stacked","tiled","separate"];
            end
            if ~ismember(mode,validModes)
                error('Invalid plotting mode.')
            end

            % Colors
            colors = {};
            if ~isempty(options.FaceColor)
                if ischar(options.FaceColor) || (isstring(options.FaceColor) && isscalar(options.FaceColor))
                    colors = {char(options.FaceColor)};
                elseif iscell(options.FaceColor)
                    colors = options.FaceColor;
                elseif isnumeric(options.FaceColor) && size(options.FaceColor,2) == 3
                    colors = num2cell(options.FaceColor,2);
                else
                    error('FaceColor must be a color, a cell array of colors, or an N-by-3 RGB matrix.')
                end
            end

            % Units
            if strcmp(varname,"combined")
                units = repelem(string(obj.parent.cfg.units),numel(obj.parent.places));
            else
                varIdx = find(strcmp(obj.parent.varnames,varname),1);
                units = string(obj.parent.cfg.units{varIdx});
            end

            % Plot
            values = data{:,:};
            if mode == "normal" || mode == "stacked"
                ax = gca;
                cla(ax,'reset');
                if type == "line"
                    h = plot(ax,x,values);
                elseif mode == "stacked"
                    b = bar(ax,values,'stacked');
                else
                    b = bar(ax,values);
                end
                if type == "bar" && ~isempty(colors)
                    for k = 1:numel(b)
                        b(k).FaceColor = colors{mod(k-1,numel(colors))+1};
                    end
                end
                if ~isempty(legendLabels)
                    if type == "line"
                        legend(ax,h,legendLabels,Location=options.LegendLocation)
                    else
                        legend(ax,b,legendLabels,Location=options.LegendLocation)
                    end
                end
                if isequal(options.YLabel,true)
                    if ~isempty(units)
                        ylabel(ax,units)
                    end
                elseif ~isequal(options.YLabel,false)
                    ylabel(ax,options.YLabel)
                end
                if strlength(titleText) > 0
                    title(ax,titleText)
                end
                if ~isempty(options.YLimits)
                    ylim(ax,options.YLimits)
                end
            else
                ax = gobjects(n,1);
                if mode == "tiled"
                    t = tiledlayout(n,1,"TileSpacing","compact","Padding","loose");
                end
                for k = 1:n
                    if mode == "tiled"
                        ax(k) = nexttile;
                    else
                        ax(k) = axes('Parent',figure);
                    end
                    if type == "line"
                        plot(ax(k),x,values(:,k));
                    else
                        b = bar(ax(k),values(:,k));
                        if ~isempty(colors)
                            b.FaceColor = colors{mod(k-1,numel(colors))+1};
                        end
                    end
                    if mode == "tiled"
                        if numel(titleText) > 1
                            title(ax(k),titleText(k))
                        elseif strlength(titleText) > 0
                            if ~isempty(legendLabels)
                                title(ax(k),legendLabels(k))
                            else
                                title(ax(k),yNamesSelected{k})
                            end
                        end
                    elseif mode == "separate" && ~isempty(titleText)
                        if isscalar(titleText)
                            title(ax(k),titleText)
                        else
                            title(ax(k),titleText(k))
                        end
                    end
                    if ~isempty(legendLabels)
                        legend(ax(k),legendLabels(k))
                    end

                    if isequal(options.YLabel,true)
                        if ~isempty(units)
                            ylabel(ax(k),units(min(k,numel(units))))
                        end
                    elseif ~isequal(options.YLabel,false)
                        ylabel(ax(k),options.YLabel)
                    end

                    if ~isempty(options.YLimits)
                        ylim(ax(k),options.YLimits)
                    end
                    if mode == "tiled" && k ~= n
                        set(ax(k),'XTickLabel',[])
                    end
                end

            end

            % X ticks for bars
            if type == "bar"
                nticks = min(numel(x),12);
                idx = round(linspace(1,numel(x),nticks));
                if mode == "normal" || mode == "stacked"
                    ax.XTick = idx;
                    ax.XTickLabel = string(x(idx));
                else
                    for k = 1:n
                        ax(k).XTick = idx;
                        ax(k).XTickLabel = string(x(idx));
                        if mode == "tiled" && k ~= n
                            set(ax(k),'XTickLabel',[])
                        end
                    end
                end
            end

            if nargout == 0
                clear ax
            end
        end

        % drawone
        function [ax, qh] = drawOne(obj,varname,type,options)
            arguments
                obj
                varname = []
                type (1,1) string = "imagescNaN"
                options (1,1) struct = struct()
            end
            qh = gobjects(0);

            isVector = type == "quiver";
            background = [];
            if isVector
                if isstring(varname)
                    varname = cellstr(varname);
                end
                if ~iscell(varname) || ~ismember(numel(varname),[2, 3])
                    error('Specify {u,v} or {ima,u,v} in a cell array.')
                end
                hasBackground = numel(varname) == 3;
                if hasBackground
                    background = varname{1};
                    vectorNames = varname(2:3);
                else
                    vectorNames = varname;
                end
                [u,coordNames,coords] = obj.getGraphData(vectorNames{1});
                [v,coordNamesV] = obj.getGraphData(vectorNames{2});
                if ~isequal(coordNames,coordNamesV) || ~isequal(size(u),size(v))
                    error('The u and v components must have matching dimensions and coordinates.')
                end
            else
                [data,coordNames,coords] = obj.getGraphData(varname);
            end

            itime = find(strcmp(coordNames,'timevec'),1);
            idepth = find(strcmp(coordNames,'depthvec'),1);

            time = options.Time;
            depth = options.Depth;
            if isempty(itime)
                time = [];
            elseif isempty(time)
                time = coords{itime}(1);
            end
            if isempty(idepth)
                depth = [];
            end
            [options.Time,options.Depth] = obj.parent.resolveTimeDepth( ...
                coordNames,coords,time,depth,options.TimeType);
            if isVector
                if ndims(u) == 3
                    if strcmp(coordNames{3},'depthvec')
                        u = u(:,:,options.Depth);
                        v = v(:,:,options.Depth);
                    else
                        u = u(:,:,options.Time);
                        v = v(:,:,options.Time);
                    end
                elseif ndims(u) == 4
                    idx = {':',':',':',':'};
                    idx{itime} = options.Time;
                    idx{idepth} = options.Depth;
                    u = u(idx{:});
                    v = v(idx{:});
                elseif ~ismatrix(u)
                    error('Vector components must be 2-D, 3-D, or 4-D.')
                end
            elseif ~ismatrix(data)
                if ndims(data) == 3
                    if strcmp(coordNames{3},'depthvec')
                        data = data(:,:,options.Depth);
                    else
                        data = data(:,:,options.Time);
                    end
                elseif ndims(data) == 4
                    idx = {':',':',':',':'};
                    idx{itime} = options.Time;
                    idx{idepth} = options.Depth;
                    data = data(idx{:});
                end
            end

            if isVector && hasBackground
                if isnumeric(background) && ismatrix(background)
                    ima = background;
                else
                    [ima,imaCoordNames] = obj.getGraphData(background);
                    if ndims(ima) == 3
                        coordName = imaCoordNames{3};
                        if size(ima,3) == 1
                            ima = ima(:,:,1);
                        elseif strcmp(coordName,'timevec')
                            ima = ima(:,:,options.Time);
                        elseif strcmp(coordName,'depthvec')
                            ima = ima(:,:,options.Depth);
                        end
                    elseif ndims(ima) == 4
                        itimeIma = find(strcmp(imaCoordNames,'timevec'),1);
                        idepthIma = find(strcmp(imaCoordNames,'depthvec'),1);
                        if isempty(itimeIma) || isempty(idepthIma)
                            error('The 4-D background must have timevec and depthvec coordinates.')
                        end
                        idx = {':',':',':',':'};
                        if size(ima,itimeIma) > 1
                            idx{itimeIma} = options.Time;
                        else
                            idx{itimeIma} = 1;
                        end
                        if size(ima,idepthIma) > 1
                            idx{idepthIma} = options.Depth;
                        else
                            idx{idepthIma} = 1;
                        end
                        ima = ima(idx{:});
                    end
                end
                if ~isequal(size(ima),size(u))
                    error('The background and vector components must have matching dimensions.')
                end
            end

            if isVector
                if options.Mask
                    u(~obj.parent.mask) = NaN;
                    v(~obj.parent.mask) = NaN;
                end
                if options.ROIMask
                    u(~obj.parent.roi.mask) = NaN;
                    v(~obj.parent.roi.mask) = NaN;
                end
                if hasBackground
                    if options.Mask
                        ima(~obj.parent.mask) = NaN;
                    end
                    if options.ROIMask
                        ima(~obj.parent.roi.mask) = NaN;
                    end
                end
            else
                if options.Mask
                    data(~obj.parent.mask) = NaN;
                end
                if options.ROIMask
                    data(~obj.parent.roi.mask) = NaN;
                end
                if strcmpi(options.DataScale,'log')
                    data(data<=0) = NaN;
                    data = log10(data);
                end
            end

            holdState = ishold;
            if options.Bluemarble && ~isempty(itime)
                blue = readBluemarble(minmax(coords{1}), minmax(coords{2}), month(coords{itime}(options.Time)));
                imagescNaN(coords{2},coords{1}, blue);
                hold on
            end

            % Contour levels
            levels = [];
            if strcmp(type,"contourf")
                if isempty(options.Levels) || isscalar(options.Levels)
                    nLevels = 11;
                    if ~isempty(options.Levels)
                        nLevels = options.Levels;
                    end
                    if strcmpi(options.DataScale,'log')
                        if isempty(options.Clims)
                            valid = 10.^data(isfinite(data));
                            clims = [min(valid) max(valid)];
                        else
                            clims = options.Clims;
                        end
                        if any(clims <= 0)
                            error('Clims must be positive when using logarithmic scale.')
                        end
                        levels = logspace(log10(clims(1)),log10(clims(2)),nLevels);
                    else
                        levels = linspace(min(data(:),[],'omitnan'), ...
                            max(data(:),[],'omitnan'),nLevels);
                    end
                else
                    levels = options.Levels;
                end
                if strcmpi(options.DataScale,'log')
                    if any(levels <= 0)
                        error('Levels must be positive when using logarithmic scale.')
                    end
                    levels = log10(levels);
                end
            end

            ncolors = numel(levels) - 1;
            switch type
                case "imagescNaN"
                    ax = imagescNaN(coords{2},coords{1},data);
                case "contourf"
                    ax = contourf(coords{2},coords{1},data,levels);
                    cmap = colormap;
                    if ncolors == 1
                        cmap = cmap(round(size(cmap,1)/2),:);
                    elseif size(cmap,1) ~= ncolors
                        cmap = interp1(linspace(0,1,size(cmap,1)),cmap,linspace(0,1,ncolors));
                    end
                    colormap(cmap)
                case "pcolor"
                    ax = pcolor(coords{2},coords{1},data);
                    shading(options.Shading)
                case "quiver"
                    [X,Y] = meshgrid(coords{2},coords{1});
                    if ~isequal(size(X),size(u))
                        error('The coordinate grid does not match the vector components.')
                    end
                    maxMag = max(hypot(u(:),v(:)),[],'omitnan');
                    if maxMag > 0
                        scale = options.VectorScale / maxMag;
                    else
                        scale = 0;
                    end
                    idx = 1:options.Step:size(u,1);
                    jdx = 1:options.Step:size(u,2);
                    X = X(idx,jdx);
                    Y = Y(idx,jdx);
                    u = u(idx,jdx);
                    v = v(idx,jdx);
                    if hasBackground
                        if strcmpi(options.DataScale,'log')
                            ima(ima <= 0) = NaN;
                            ima = log10(ima);
                        end
                        imagescNaN(coords{2},coords{1},ima);
                        hold on
                    end

                    switch options.Type
                        case "normal"
                            u = u * scale;
                            v = v * scale;
                            ax = quiver(X,Y,u,v,'AutoScale','off','Color',options.Color);
                        case "color"
                            if ~isempty(options.Clims)
                                options.Limits = options.Clims;
                            end
                            if ~isempty(options.Bins)
                                ax = gca;
                                qh = quiverColorBins(X,Y,u,v,Scale=options.VectorScale,...
                                    Bins=options.Bins,Limits=options.Limits,...
                                    ColorMap=options.ColorMap,ColorBar=options.ColorBar);
                            else
                                qh = quiverColor(coords{2}(jdx),coords{1}(idx),u,v,NTicks=options.NTicks,...
                                    Scale=options.VectorScale,NColors=options.NColors,...
                                    Limits=options.Limits,ColorMap=options.ColorMap,...
                                    ColorBar=options.ColorBar);
                                ax = gca;
                            end
                            if options.ColorBar
                                varIdx = find(strcmp(obj.parent.cfg.varnames,vectorNames{1}),1);
                                colorbarLabel(obj.parent.cfg.units{varIdx})
                            end
                    end

                    if isprop(obj.parent,'quiverRef')
                        ref = obj.parent.quiverRef;
                        ref.X = X;
                        ref.Y = Y;
                        ref.VectorScale = options.VectorScale;
                        ref.Color = options.Color;
                        ref.varnames = vectorNames;
                        ref.Scale = scale;
                        obj.parent.quiverRef = ref;
                    end
            end

            clims = options.Clims;
            if isempty(clims) && strcmp(type,"contourf") && ~isempty(levels)
                clims = levels([1 end]);
                if strcmpi(options.DataScale,'log')
                    clims = 10.^clims;
                end
            end
            if ~isempty(clims)
                if strcmpi(options.DataScale,'log')
                    if any(clims <= 0)
                        error('Clims must be positive when using logarithmic scale.')
                    end
                    clims = log10(clims);
                end
                clim(clims)
            end

            %Colorbar individual
            if options.AddColorbar && ~(isVector && options.Type == "color" && options.ColorBar)
                cb = colorbar;
                if strcmp(type,"contourf")
                    cb.Ticks = levels;
                    if strcmpi(options.DataScale,'log')
                        cb.TickLabels = compose('%g',10.^levels);
                    end
                elseif strcmpi(options.DataScale,'log')
                    cb = logbar(cb,10.^cb.Limits);
                end
                if isempty(varname)
                    varIdx = 1;
                elseif isnumeric(varname) && isscalar(varname)
                    varIdx = varname;
                else
                    varIdx = find(strcmp(obj.parent.varnames,varname),1);
                end
                cb.Label.String = obj.parent.cfg.units{varIdx};
                if ~strcmpi(options.DataScale,'log')
                    cb.TickLabels = compose('%.1f', cb.Ticks);
                end
            end

            if options.Land && ~options.Bluemarble
                drawLand([],[],'h',options.LandColor)
            end
            daspect([1,1,1])

            %Titles
            if islogical(options.Titles)
                if options.Titles
                    coordValues = coords;
                    if ~isempty(itime)
                        coordValues{itime} = coords{itime}(options.Time);
                    end
                    if ~isempty(idepth)
                        coordValues{idepth} = coords{idepth}(options.Depth);
                    end
                    titleText = obj.getTitle(varname,coordNames,coordValues,options.DateFormat);
                    title(gca,titleText)
                end
            elseif ischar(options.Titles) || (isstring(options.Titles) && isscalar(options.Titles))
                title(gca,options.Titles)
            else
                error('Titles must be a logical value or text.')
            end

            if ~holdState
                hold off
            end
        end

        % drawmosaic
        function ax = drawMosaic(obj,data,coords,type,options,vectorData,varIdx)
            if nargin < 6
                vectorData = [];
            end
            % Validate data
            hasBackground = ~isempty(data);
            hasVectors = nargin >= 6 && ~isempty(vectorData);
            if hasBackground
                assert(ndims(data) == 3,'data must be a 3-D array.')
                assert(size(data,1) == numel(coords{1}), ...
                    'The first dimension of data must match latitude.')
                assert(size(data,2) == numel(coords{2}), ...
                    'The second dimension of data must match longitude.')
                nLayers = size(data,3);
            elseif hasVectors
                nLayers = size(vectorData{1},3);
            else
                error('No data available for mosaic plotting.')
            end

            % Grid
            if isempty(options.Grid)
                if nLayers > 12
                    error('Grid must be specified for more than 12 layers.')
                end
                gridList = [1 1; 2 1; 3 1; 2 2; 3 2; 3 2; ...
                    4 2; 4 2; 3 3; 5 2; 4 3; 4 3];
                grid = gridList(nLayers,:);
            else
                grid = options.Grid;
            end
            nPlots = min(nLayers,prod(grid));

            % Geographic resources
            if options.Land
                latlims = minmax(coords{1});
                lonlims = minmax(coords{2});
                land = gshhgLand(latlims,lonlims,'h');
            end

            % Blue Marble
            blue = cell(1,12);
            if options.Bluemarble
                if isempty(options.Time)
                    blue{1} = readBluemarble(minmax(coords{1}),minmax(coords{2}));
                    months = ones(1,nPlots);
                elseif isscalar(options.Time)
                    months = repmat(month(options.Time),1,nPlots);
                elseif numel(options.Time) >= nPlots
                    months = month(options.Time(1:nPlots));
                else
                    error('Time must contain one value or one value per layer.')
                end
            end

            % Figure and layout
            if isempty(options.Colormap)
                fig = figure;
            else
                fig = figure('Colormap',options.Colormap);
            end
            t = tiledlayout(fig,grid(1),grid(2), ...
                'TileSpacing','compact','Padding','compact');
            ax = gobjects(nPlots,1);

            % Panel options
            panelOptions = options;
            if hasVectors
                panelOptions.ColorMap = options.VectorColor;
                panelOptions.ColorBar = false;
            end
            panelOptions.Land = false;
            panelOptions.Bluemarble = false;
            panelOptions.AddColorbar = false;
            panelOptions.Titles = false;

            % Contour levels
            if type == "contourf"
                if isempty(options.Levels) || isscalar(options.Levels)
                    nLevels = 11;
                    if ~isempty(options.Levels)
                        nLevels = options.Levels;
                    end
                    if strcmpi(options.DataScale,'log')
                        valid = data(data > 0);
                        clims = options.Clims;
                        if isempty(clims)
                            clims = [min(valid,[],'omitnan') max(valid,[],'omitnan')];
                        end
                        levels = logspace(log10(clims(1)),log10(clims(2)),nLevels);
                    else
                        levels = linspace(min(data(:),[],'omitnan'), ...
                            max(data(:),[],'omitnan'),nLevels);
                    end
                else
                    levels = options.Levels;
                end
                panelOptions.Levels = levels;
                panelOptions.DataScale = "linear";
                if strcmpi(options.DataScale,'log')
                    data(data <= 0) = NaN;
                    data = log10(data);
                    panelOptions.Levels = log10(levels);
                    if ~isempty(options.Clims)
                        panelOptions.Clims = log10(options.Clims);
                    end
                end
            end

            % Vector type
            if hasVectors
                vectorType = "quiver";
                vectorOptions = panelOptions;
            end

            % Draw panels
            for k = 1:nPlots
                ax(k) = nexttile(t);

                % Blue Marble
                if options.Bluemarble
                    imonth = months(k);
                    if isempty(blue{imonth})
                        blue{imonth} = readBluemarble( ...
                            minmax(coords{1}),minmax(coords{2}),imonth);
                    end
                    imagescNaN(coords{2},coords{1},blue{imonth});
                    hold on
                end

                % Data
                if ~isempty(data)
                    obj.drawOne(data(:,:,k),type,panelOptions);
                end
                if ~isempty(vectorData)
                    obj.drawOne({vectorData{1}(:,:,k),vectorData{2}(:,:,k)}, ...
                        vectorType,vectorOptions);
                end

                % Land
                if options.Land
                    mapshow(ax(k),land,'FaceColor',options.LandColor);
                end

                % Axes
                set(ax(k),'TickDir','out')
                box(ax(k),'on')
                axis(ax(k),[minmax(coords{2}),minmax(coords{1})])
                daspect(ax(k),[1 1 1])

                if k <= nPlots-grid(2)
                    set(ax(k),'XTickLabel',[])
                end
                if mod(k-1,grid(2)) ~= 0
                    set(ax(k),'YTickLabel',[])
                end

                % Titles
                if ~isempty(options.Titles)
                    titles = options.Titles;
                    if ischar(titles) || isstring(titles)
                        titles = cellstr(titles);
                    end
                    if k <= numel(titles)
                        title(ax(k),titles{k})
                    end
                end
            end

            % Color limits
            clims = [];
            if hasBackground
                if type == "contourf"
                    clims = levels([1 end]);
                elseif ~isempty(options.Clims)
                    clims = options.Clims;
                elseif ~isempty(options.Pivot)
                    dmax = max(abs(data(:)-options.Pivot),[],'omitnan');
                    clims = options.Pivot + [-dmax dmax];
                elseif strcmpi(options.DataScale,'log')
                    valid = data(data > 0);
                    clims = [min(valid,[],'omitnan') max(valid,[],'omitnan')];
                end
                if ~isempty(clims)
                    if strcmpi(options.DataScale,'log')
                        if any(clims <= 0)
                            error('Clims must be positive when using logarithmic scale.')
                        end
                        clims = log10(clims);
                    end
                    clim(ax,clims)
                end
            end

            % Shared colorbar
            if options.AddColorbar
                cb = colorbar(ax(end));
                if strcmpi(options.DataScale,'log')
                    cb = logbar(cb,10.^clims);
                elseif type == "contourf"
                    cb.Ticks = levels;
                end
                cb.Layout.Tile = 'east';
                cb.Label.String = obj.parent.cfg.units{varIdx};
                if ~strcmpi(options.DataScale,'log')
                    cb.TickLabels = compose('%.2f', cb.Ticks);
                end
            end
        end

        % getGraphData
        function [data,coordNames,coords] = getGraphData(obj,varname)
            if isempty(varname)
                varname = obj.parent.varnames{1};
            elseif isnumeric(varname) && isscalar(varname)
                if ~isfinite(varname) || varname ~= fix(varname) || ...
                        varname < 1 || varname > numel(obj.parent.varnames)
                    error('Variable index must be a valid integer between 1 and %d.', ...
                        numel(obj.parent.varnames))
                end
                varname = obj.parent.varnames{varname};
            end
            hasVarCoords = false;
            if ischar(varname) || (isstring(varname) && isscalar(varname))
                varname = char(varname);
                data = obj.parent.(varname);
                if isfield(obj.parent.cfg,'varcoords') && isfield(obj.parent.cfg.varcoords,varname)
                    coordNames = obj.parent.cfg.varcoords.(varname);
                    hasVarCoords = true;
                else
                    coordNames = obj.parent.cfg.coords(:)';
                end
            else
                data = varname;
                coordNames = obj.parent.cfg.coords(:)';
            end
            sz = size(data);
            if ndims(data) >= 2 && ~hasVarCoords && ...
                    isprop(obj.parent,'latvec') && isprop(obj.parent,'lonvec') && ...
                    sz(1) == numel(obj.parent.latvec) && sz(2) == numel(obj.parent.lonvec)
                cfgCoords = obj.parent.cfg.coords(:)';
                coordNames = {'latvec','lonvec'};
                candidates = setdiff(cfgCoords,coordNames,'stable');
                if numel(sz) == 4
                    coordNames = cfgCoords;
                else
                    for k = 3:numel(sz)
                        matches = false(size(candidates));
                        for j = 1:numel(candidates)
                            matches(j) = numel(obj.parent.(candidates{j})) == sz(k);
                        end
                        idx = find(matches);
                        if isempty(idx)
                            error('Cannot identify the coordinate for dimension %d.',k)
                        elseif numel(idx) > 1
                            if k <= numel(cfgCoords) && ...
                                    any(strcmp(cfgCoords{k},candidates(idx))) && ...
                                    numel(obj.parent.(cfgCoords{k})) == sz(k)
                                idx = find(strcmp(candidates, cfgCoords{k}),1);
                            else
                                error('Cannot uniquely identify the coordinate for dimension %d.',k)
                            end
                        end
                        coordNames{k} = candidates{idx};
                        candidates(idx) = [];
                    end
                end
            end
            coords = cell(size(coordNames));
            for k = 1:numel(coordNames)
                coords{k} = obj.parent.(coordNames{k});
            end
            coordNames = coordNames(1:numel(sz));
            coords = coords(1:numel(sz));
            for k = 1:numel(sz)
                if sz(k) ~= numel(coords{k})
                    error('Dimension %d does not match coordinate %s.',k,coordNames{k})
                end
            end
        end

        % Mosaic Titles
        function titles = getMosaicTitles(obj,titleOption,timeIdx,dateFormat)
            if isequal(titleOption,true)
                if isdatetime(obj.parent.timevec(timeIdx))
                    titles = string(obj.parent.timevec(timeIdx),dateFormat);
                else
                    titles = string(obj.parent.timevec(timeIdx));
                end
            elseif isempty(titleOption)
                titles = strings(0,1);
            else
                titles = string(titleOption);
            end
        end

        % Titles
        function titleText = getTitle(obj,varname,coordNames,coordValues,dateFormat)
            if nargin < 5 || isempty(dateFormat)
                dateFormat = 'yyyy-MM-dd';
            end
            if isnumeric(varname) && isscalar(varname)
                varname = obj.parent.varnames{varname};
            end
            titleParts = strings(0,1);
            if isempty(varname)
                varname = obj.parent.varnames{1};
            end
            if iscell(varname)
                varname = strjoin(string(varname),', ');
            end
            titleParts(end+1) = string(varname);
            for k = 1:numel(coordNames)
                name = coordNames{k};
                value = coordValues{k};
                if isempty(value) || ~isscalar(value)
                    continue
                end
                switch name
                    case 'latvec'
                        lat = abs(value);
                        if value < 0
                            hemisphere = 'S';
                        else
                            hemisphere = 'N';
                        end
                        titleParts(end+1) = sprintf('%.2f°%s',lat,hemisphere);
                    case 'lonvec'
                        lon = mod(value,360);
                        if lon > 180
                            lon = lon - 360;
                        end
                        if lon < 0
                            hemisphere = 'W';
                        else
                            hemisphere = 'E';
                        end
                        titleParts(end+1) = sprintf('%.2f°%s',abs(lon),hemisphere);
                    case 'depthvec'
                        titleParts(end+1) = sprintf('%.1f m',value);
                    case 'timevec'
                        if isdatetime(value)
                            titleParts(end+1) = string(value,dateFormat);
                        else
                            titleParts(end+1) = string(value);
                        end
                end
            end
            titleText = strjoin(titleParts,' | ');
        end

        % referenceVector
        function ref = referenceVector(obj,varnames,options)
            arguments
                obj
                varnames (1,2) cell
                options.Method = "max"
                options.Threshold = NaN
                options.MagRef = NaN
            end

            [u,coordNames,coords] = obj.getGraphData(varnames{1});
            [v,coordNamesV,coordsV] = obj.getGraphData(varnames{2});
            if ~isequal(coordNames,coordNamesV) || ...
                    ~isequal(coords,coordsV) || ~isequal(size(u),size(v))
                error('The u and v components must have matching dimensions and coordinates.')
            end

            ref = getReferenceVector({u,v},method=options.Method,...
                threshold=options.Threshold,magRef=options.MagRef,reference="all");
            if ~isprop(obj.parent,'quiverRef')
                obj.parent.addprop('quiverRef');
            end
            obj.parent.quiverRef = ref;
        end

        % RemoveRef
        function removeRef(obj)
            if ~isprop(obj.parent,'quiverRefHandles')
                return
            end
            handles = obj.parent.quiverRefHandles;
            if isempty(handles)
                return
            end
            if isgraphics(handles.Arrow)
                delete(handles.Arrow)
            end
            if isgraphics(handles.Text)
                delete(handles.Text)
            end
            obj.parent.quiverRefHandles = [];
        end



    end
end
