% oceanData class
%
% ODT philosophy:
% Standalone functions implement the algorithms.
% oceanData methods organize inputs and outputs and return oceanData
% objects or the natural output type (table, figure, etc.).
%
% EGR 2026, with AI assistance.

classdef oceanData < dynamicprops & matlab.mixin.CustomDisplay
    properties
        coords
        varnames
        cfg
    end

    properties (Dependent)
        graphics
        geo
        transform
        grid
        tabular
        stats
        bio
        series
        rotate
    end

    methods
        function obj = oceanData(S,cfg)
            if nargin == 0
                return
            end
            if nargin == 1
                cfg = obj.createCfg(S);
            end
            if nargin == 1 || nargin == 2
                cfg = obj.validateDimensions(S,cfg);
            end
            obj.cfg = cfg;
            obj.coords = cfg.coords;
            obj.varnames = cfg.varnames;
            if strcmpi(cfg.filetype,'tabular')
                for k = 1:numel(cfg.coords)
                    name = cfg.coords{k};
                    if ismember(name,S.data.Properties.VariableNames)
                        coordName = name;
                    else
                        coordName = cfg.coordsbase{k};
                    end
                    addprop(obj,name);
                    obj.(name) = S.data.(coordName);
                end
                addprop(obj,'data');
                obj.data = S.data(:,cfg.varnames);
                return
            end
            for k = 1:numel(cfg.coords)
                name = cfg.coords{k};
                addprop(obj,name);
                obj.(name) = S.(name);
            end
            for k = 1:numel(cfg.varnames)
                name = cfg.varnames{k};
                addprop(obj,name);
                obj.(name) = S.(name);
            end
            if isfield(S,'mask')
                addprop(obj,'mask');
                obj.mask = S.mask;
            end
        end

        % AddProp
        function p = addprop(obj,name,value,options)
            arguments
                obj
                name
                value = []
                options.Replace (1,1) logical = false
            end

            if nargin == 3 && isa(name,"oceanData")
                source = name;
                name = string(value);
                if ~isscalar(source) || ~isscalar(name) || ~isprop(source,name)
                    error("Source property does not exist.")
                end
                if isprop(obj,name)
                    if ~options.Replace
                        error("Property '%s' already exists in destination. Use Replace=true to overwrite it.",name)
                    end
                    findprop(obj,char(name));
                else
                    addprop@dynamicprops(obj,char(name));
                end
                obj.(name) = source.(name);
                return
            end

            name = string(name);
            if ~isscalar(name) || strlength(name) == 0
                error("Property name must be a nonempty string.")
            end
            parts = split(name,".");
            if isscalar(parts)
                p = addprop@dynamicprops(obj,char(name));
                if nargin == 3
                    obj.(name) = value;
                end
                return
            end
            if numel(parts) ~= 2 || any(strlength(parts) == 0)
                error("Only one level of nested properties is supported.")
            end
            root = parts(1);
            field = parts(2);
            if ~isprop(obj,root)
                p = addprop@dynamicprops(obj,char(root));
                obj.(root) = struct;
            else
                p = findprop(obj,char(root));
                if ~isstruct(obj.(root)) || ~isscalar(obj.(root))
                    error("Property '%s' must contain a scalar structure.",root)
                end
            end
            roi = obj.(root);
            if isfield(roi,char(field))
                error("Field '%s' already exists in property '%s'.",field,root)
            end
            roi.(char(field)) = value;
            obj.(root) = roi;
        end

        % ResolveTimeDepth
        function [timeIdx, depthIdx] = resolveTimeDepth(~, coordNames, coords, time, depth, timeType)
            timeIdx = time;
            depthIdx = depth;
            itime = find(strcmp(coordNames, 'timevec'), 1);
            idepth = find(strcmp(coordNames, 'depthvec'), 1);
            if nargin < 6
                timeType = [];
            end

            %Time
            if ~isempty(time)
                if isempty(itime)
                    error('The variable does not contain a time coordinate.')
                end
                timevec = coords{itime};
                if ~isempty(timeType)
                    timeMask = indexDates(timevec, time, timeType);
                    timeIdx = find(timeMask);
                    if isempty(timeIdx)
                        error('The requested time selection is not available in timevec.')
                    end
                else
                    if isdatetime(time)
                        if ~isscalar(time)
                            error('Time must be a single datetime value.')
                        end
                        requestedTime = time;
                    elseif isnumeric(time) && isvector(time) && ismember(numel(time), [2, 3])
                        if any(~isfinite(time) | time ~= fix(time))
                            error('Time values must be finite integers.')
                        end
                        if numel(time) == 2
                            requestedTime = datetime(time(1), time(2), 1);
                        else
                            requestedTime = datetime(time(1), time(2), time(3));
                        end
                    else
                        error('Time must be a datetime scalar, [year, month] or [year, month, day].')
                    end
                    idx = find(year(timevec) == year(requestedTime) & ...
                        month(timevec) == month(requestedTime) & ...
                        day(timevec) == day(requestedTime), 1);
                    if isempty(idx)
                        idx = find(year(timevec) == year(requestedTime) & ...
                            month(timevec) == month(requestedTime), 1);
                    end
                    if isempty(idx)
                        error('The requested year and month are not available in timevec.')
                    end
                    timeIdx = idx;
                end
            end

            %Depth
            if ischar(depth) || isstring(depth)
                if isempty(idepth)
                    error('The variable does not contain a depth coordinate.')
                end
                depthValue = str2double(depth);
                if isnan(depthValue)
                    error('Depth must be a numeric index or depth value.')
                end
                [~, depthIdx] = min(abs(coords{idepth} - depthValue));
            elseif isempty(idepth)
                if depth ~= 1
                    error('The variable does not contain a depth coordinate.')
                end
            elseif ~isempty(depth) && any(depth < 1 | depth > numel(coords{idepth}) | depth ~= fix(depth))
                error('Depth index exceeds the available depth levels.')
            end
        end

        % Export tabular data
        function export(obj,filename,varname,options)
            arguments
                obj
                filename (1,1) string = string.empty
                varname (1,:) string = string.empty
                options.metadata (1,1) logical = false
                options.header = string.empty
                options.Delimiter (1,1) string = ", "
                options.Decimals (1,1) double {mustBeInteger,mustBeNonnegative} = 4
                options.DateFormat (1,1) string = ""
            end

            if endsWith(filename,".nc","IgnoreCase",true)
                writeNC(obj,filename,varname);
                return
            end

            data = obj.(varname);
            metadata = struct;
            if options.metadata
                metadata.coords = obj.coords;
                metadata.varnames = varname;
                metadata.places = obj.places;
                metadata.points = obj.points;
            end
            writeTabular(data,filename,metadata=metadata, ...
                Delimiter=strip(options.Delimiter),Decimals=options.Decimals, ...
                DateFormat=options.DateFormat)
        end

        %update
        function cfg = updateCfg(obj,S,varnames,operation)
            cfg = obj.cfg;
            cfg.varnames = varnames;
            cfg.index = 1:numel(varnames);
            cfg.filetype = "derived";
            cfg.info.operation = operation;
            cfg.info.filetype = cfg.filetype;
            cfg.info.varnames = varnames;
            cfg.info.coords = cfg.coords;
            cfg.info.coordsbase = cfg.coordsbase;
            cfg.info.nvars = numel(varnames);
            cfg.info.ncoords = numel(cfg.coords);
            cfg.info.size = cellfun(@(x)numel(S.(x)),cfg.coords);
            cfg.info.ndims = numel(cfg.coords);
        end


        % Add variables from another oceanData object or independent arrays
        function obj = addVar(obj,varargin)
            options.TimeResolution = "exact";
            options.Units = "";

            % Parse name-value options
            args = varargin;
            while numel(args) >= 2
                key = lower(string(args{end-1}));
                if key == "timeresolution"
                    options.TimeResolution = string(args{end});
                elseif key == "units"
                    options.Units = string(args{end});
                else
                    break
                end
                args(end-1:end) = [];
            end
            if ~ismember(options.TimeResolution,["exact","hourly","daily","monthly","yearly"])
                error("Invalid TimeResolution option.")
            end

            % Identify input mode
            if all(cellfun(@(x)iscell(x) && numel(x) == 2,args))
                pairs = args;
                manual = false;
            elseif numel(args) == 3
                pairs = {args};
                manual = true;
            else
                error("Use addVar({source,varname}) or addVar(name,data,coords).")
            end

            for k = 1:numel(pairs)
                item = pairs{k};

                if manual
                    name = string(item{1});
                    data = item{2};
                    varCoords = item{3};
                    units = options.Units;
                    if isstring(varCoords)
                        varCoords = cellstr(varCoords);
                    end
                    if ~iscellstr(varCoords) || isempty(varCoords)
                        error("Coordinates must be provided as a cell array of names.")
                    end
                    if ~isscalar(name) || ~isvarname(name)
                        error("Variable name must be a valid MATLAB identifier.")
                    end
                    if ~all(ismember(varCoords,obj.coords))
                        error("One or more coordinates are not registered in the destination object.")
                    end
                    if ~all(cellfun(@(x)isprop(obj,x),varCoords))
                        error("One or more coordinate properties are missing from the destination object.")
                    end
                    if ~isnumeric(data) && ~islogical(data)
                        error("Variable data must be numeric or logical.")
                    end
                    if isprop(obj,name)
                        error("Variable '%s' already exists in destination.",name)
                    end
                    coordSize = cellfun(@(x)numel(obj.(x)),varCoords);
                    dataSize = size(data);
                    if numel(dataSize) > numel(coordSize) && any(dataSize(numel(coordSize)+1:end) ~= 1)
                        error("Variable dimensions do not match the specified coordinates.")
                    end
                    dataSize(end+1:numel(coordSize)) = 1;
                    if ~isequal(dataSize,coordSize)
                        error("Variable dimensions do not match the specified coordinates.")
                    end
                else
                    source = item{1};
                    name = string(item{2});
                    if ~isa(source,"oceanData") || ~isscalar(source)
                        error("Source must be a scalar oceanData object.")
                    end
                    if ~isscalar(name) || ~ismember(name,source.varnames)
                        error("Variable '%s' does not exist in source.",name)
                    end
                    if isprop(obj,name)
                        error("Variable '%s' already exists in destination.",name)
                    end

                    % Get variable coordinates and units
                    if isfield(source.cfg,'varcoords') && isfield(source.cfg.varcoords,char(name))
                        varCoords = source.cfg.varcoords.(char(name));
                    else
                        varCoords = source.coords;
                    end
                    sourceIdx = find(strcmp(source.varnames,name),1);
                    units = "";
                    if isfield(source.cfg,'units') && numel(source.cfg.units) >= sourceIdx
                        units = string(source.cfg.units{sourceIdx});
                    end
                    data = source.(name);

                    % Validate spatial coordinates
                    if ismember("latvec",varCoords) && ismember("lonvec",varCoords)
                        if ~isequal(size(obj.latvec),size(source.latvec)) || ...
                                ~isequal(size(obj.lonvec),size(source.lonvec)) || ...
                                any(abs(obj.latvec-source.latvec) > 1e-5) || ...
                                any(abs(obj.lonvec-source.lonvec) > 1e-5)
                            error("Spatial coordinates do not match.")
                        end
                    end

                    % Validate time coordinates
                    if ismember("timevec",varCoords)
                        if ~isprop(obj,"timevec") || ~isprop(source,"timevec")
                            error("Both objects must contain timevec.")
                        end
                        switch options.TimeResolution
                            case "exact"
                                match = isequal(obj.timevec,source.timevec);
                            case "hourly"
                                match = isequal(dateshift(obj.timevec,"start","hour"), ...
                                    dateshift(source.timevec,"start","hour"));
                            case "daily"
                                match = isequal(dateshift(obj.timevec,"start","day"), ...
                                    dateshift(source.timevec,"start","day"));
                            case "monthly"
                                match = isequal(year(obj.timevec),year(source.timevec)) && ...
                                    isequal(month(obj.timevec),month(source.timevec));
                            case "yearly"
                                match = isequal(year(obj.timevec),year(source.timevec));
                        end
                        if ~match
                            error("Time coordinates do not match at the specified resolution.")
                        end
                    end

                    % Validate depth coordinates
                    if ismember("depthvec",varCoords)
                        if ~isprop(obj,"depthvec") || ~isprop(source,"depthvec")
                            error("Both objects must contain depthvec.")
                        end
                        if ~isequal(size(obj.depthvec),size(source.depthvec)) || ...
                                any(abs(obj.depthvec-source.depthvec) > 0.1)
                            error("Depth coordinates must match.")
                        end
                    end

                    % Validate variable dimensions against destination coordinates
                    coordSize = cellfun(@(x)numel(obj.(x)),varCoords);
                    dataSize = size(data);
                    if numel(dataSize) > numel(coordSize) && any(dataSize(numel(coordSize)+1:end) ~= 1)
                        error("Variable dimensions do not match destination coordinates.")
                    end
                    dataSize(end+1:numel(coordSize)) = 1;
                    if ~isequal(dataSize,coordSize)
                        error("Variable dimensions do not match destination coordinates.")
                    end
                end

                % Register variable and metadata
                name = char(name);
                addprop(obj,name);
                obj.(name) = data;
                obj.varnames{end+1} = name;
                obj.cfg.varnames = obj.varnames;
                obj.cfg.varcoords.(name) = varCoords;
                obj.cfg.index = 1:numel(obj.varnames);

                if ~isfield(obj.cfg,'units') || isempty(obj.cfg.units)
                    obj.cfg.units = repmat({""},1,numel(obj.varnames)-1);
                end
                obj.cfg.units{end+1} = char(units);

                obj.cfg.info.varnames = obj.varnames;
                obj.cfg.info.nvars = numel(obj.varnames);
            end
        end


        % Funciones
        function p = get.graphics(obj)
            p = oceanDataGraphics(obj);
        end
        function g = get.geo(obj)
            g = oceanDataGeo(obj);
        end
        function t = get.transform(obj)
            t = oceanDataTransform(obj);
        end
        function obj = get.grid(obj)
            obj = oceanDataGrid(obj);
        end
        function obj = get.tabular(obj)
            obj = oceanDataTabular(obj);
        end
        function obj = get.stats(obj)
            obj = oceanDataStats(obj);
        end
        function obj = get.series(obj)
            obj = oceanDataSeries(obj);
        end
        function obj = get.rotate(obj)
            obj = oceanDataTransform(obj);
        end

    end

    methods (Static)
        function od = build(S)
            if ~isstruct(S) || ~all(isfield(S,{'varnames','coords','cfg'}))
                error('Input must be a struct containing varnames, coords and cfg.')
            end
            od = oceanData;
            od.varnames = S.varnames;
            od.coords = S.coords;
            od.cfg = S.cfg;
            names = fieldnames(S);
            names(ismember(names,{'varnames','coords','cfg'})) = [];
            for k = 1:numel(names)
                name = names{k};
                if isprop(od,name)
                    error('Property "%s" already exists in oceanData.',name)
                end
                addprop(od,name);
                od.(name) = S.(name);
            end
        end
    end

    methods (Access = private)
        function S = struct(obj)
            S = struct;
            for k = 1:numel(obj.coords)
                name = obj.coords{k};
                S.(name) = obj.(name);
            end
            for k = 1:numel(obj.varnames)
                name = obj.varnames{k};
                S.(name) = obj.(name);
            end
        end

        function cfg = createCfg(~, S)
            names = fieldnames(S);
            coordNames = {'latvec', 'lonvec', 'depthvec', 'timevec'};
            coordBaseNames = {'lat', 'lon', 'depth', 'time'};
            icoords = ismember(coordNames,names);
            cfg.filetype = "memory";
            cfg.coords = coordNames(icoords);
            cfg.coordsbase = coordBaseNames(icoords);
            if isempty(cfg.coords)
                error("No coordinate vectors found.")
            end
            cfg.varnames = names(~ismember(names,coordNames));
            if isempty(cfg.varnames)
                error("No data variables found.")
            end
            cfg.varcoords = struct;
            for k = 1:numel(cfg.varnames)
                name = cfg.varnames{k};
                if istable(S.(name))
                    continue
                end
                sz = size(S.(name));
                nd = numel(sz);
                if nd > numel(cfg.coords)
                    error("Variable '%s' has more dimensions than available coordinates.",name)
                end
                combinations = nchoosek(1:numel(cfg.coords),nd);
                matches = false(size(combinations,1),1);
                for j = 1:size(combinations,1)
                    coordSize = cellfun(@(x)numel(S.(x)),cfg.coords(combinations(j,:)));
                    matches(j) = isequal(sz,coordSize);
                end
                candidates = combinations(matches,:);
                if isempty(candidates)
                    error("Cannot identify coordinates for variable '%s'.",name)
                elseif size(candidates,1) > 1
                    error("Coordinate assignment for variable '%s' is ambiguous. Specify cfg.varcoords explicitly.",name)
                end
                cfg.varcoords.(name) = cfg.coords(candidates);
            end
            cfg.index = 1:numel(cfg.varnames);
            cfg.info.filename = "";
            cfg.info.filetype = cfg.filetype;
            cfg.info.varnames = cfg.varnames;
            cfg.info.coords = cfg.coords;
            cfg.info.coordsbase = cfg.coordsbase;
            cfg.info.nvars = numel(cfg.varnames);
            cfg.info.ncoords = numel(cfg.coords);
            cfg.info.size = [];
            cfg.lonref = [];
        end

        function cfg = validateDimensions(~, S, cfg)
            szcoords = cellfun(@(x)numel(S.(x)),cfg.coords);
            cfg.info.size = szcoords;
            cfg.info.ndims = numel(szcoords);
            if ~isfield(cfg,'varcoords')
                cfg.varcoords = struct;
            end
            for k = 1:numel(cfg.varnames)
                name = cfg.varnames{k};
                if istable(S.(name))
                    continue
                end
                if ~isfield(cfg.varcoords,name)
                    error("Coordinate information is missing for variable '%s'.",name)
                end
                coords = cfg.varcoords.(name);
                if ~all(ismember(coords,cfg.coords))
                    error("Variable '%s' references coordinates not registered in cfg.coords.",name)
                end
                if ~all(cellfun(@(x)isfield(S,x),coords))
                    error("One or more coordinate vectors for variable '%s' are missing.",name)
                end
                sz = size(S.(name));
                coordSize = cellfun(@(x)numel(S.(x)),coords);
                if ~isequal(sz,coordSize)
                    error("Variable '%s' dimensions are inconsistent with its coordinate vectors.",name)
                end
            end
        end

    end

    methods (Access = protected)
        function propgrp = getPropertyGroups(obj)
            if ~isscalar(obj)
                propgrp = getPropertyGroups@matlab.mixin.CustomDisplay(obj);
                return
            end
            hiddenProps = {'graphics','geo','transform','grid','tabular','stats', 'series', 'rotate'};
            propList = properties(obj);
            propList(ismember(propList,hiddenProps)) = [];
            propgrp = matlab.mixin.util.PropertyGroup(propList);
        end
    end
end
