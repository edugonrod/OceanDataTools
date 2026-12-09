classdef oceanDataGrid < handle
    properties (SetAccess = private, Hidden)
        parent
    end
    methods
        function obj = oceanDataGrid(parent)
            obj.parent = parent;
        end

        % ExtractValues
        function od = extractValues(obj,varnames,points,opts)
            arguments
                obj
                varnames
                points = []
                opts.Depth = []
                opts.Combine (1,1) logical = false
                opts.Mode (1,1) string {mustBeMember(opts.Mode,["points", "polygons", "all"])} = "points"
                opts.Places string = string(missing)
                opts.RemoveEmptyPlaces (1,1) logical = false
                opts.Stat (1,1) string {mustBeMember(opts.Stat,["mean", "min", "max", "std", "median", "sum"])} = "mean"
                opts.TableMode (1,1) string {mustBeMember(opts.TableMode,["series", "wide", "tidy"])} = "series"
                opts.Time = []
            end

            if isempty(varnames)
                varnames = obj.parent.varnames;
            end
            varnames = string(varnames);
            mode = lower(opts.Mode);
            removeEmptyPlaces = opts.RemoveEmptyPlaces;
            tableMode = opts.TableMode;
            combine = opts.Combine;
            places = opts.Places(:);
            hasPlaces = ~all(ismissing(places));
            roiPlaces = string.empty(0,1);

            % ROI coordinates
            if isempty(points) && mode ~= "all"
                if ~isprop(obj.parent,"roi") || ~isstruct(obj.parent.roi) || ~isfield(obj.parent.roi,mode)
                    error('No coordinates provided and no ROI available for mode "%s".',mode)
                end
                roi = obj.parent.roi.(mode);
                if isfield(obj.parent.roi,"places")
                    roiPlaces = string(obj.parent.roi.places(:));
                end
                if ~istable(roi) || ~all(ismember(["lats","lons"],string(roi.Properties.VariableNames)))
                    error('The stored ROI for mode "%s" must be a table with lats and lons.',mode)
                end
                points = {roi.lats,roi.lons};
            end

            extractArgs = {'Mode', mode, 'Stat', opts.Stat};
            if hasPlaces
                if any(ismissing(places) | strlength(places) == 0)
                    error('Places must contain nonempty names.')
                end
                if mode == "all"
                    error('The places option is only available in points or polygon mode.')
                end
            end

            % Vectors
            vectors = cellfun(@(x)obj.parent.(x),obj.parent.coords,'UniformOutput',false);
            if isstruct(points)
                points = {points.lats,points.lons,points.times,points.depths};
            end
            if isempty(points)
                points = cell(1,numel(vectors));
            end

            % Points
            points(end+1:numel(vectors)) = {[]};
            % ROI coordinates
            if isempty(points{1}) || isempty(points{2})
                if mode ~= "all"
                    if ~isprop(obj.parent,"roi") || ~isfield(obj.parent.roi,mode)
                        error('No coordinates provided and no ROI available for mode "%s".',mode)
                    end
                    roi = obj.parent.roi.(mode);
                    if isfield(obj.parent.roi,"places")
                        roiPlaces = string(obj.parent.roi.places(:));
                    end
                    if ~istable(roi) || ~all(ismember(["lats","lons"],string(roi.Properties.VariableNames)))
                        error('The stored ROI for mode "%s" must be a table with lats and lons.',mode)
                    end
                    points{1} = roi.lats;
                    points{2} = roi.lons;
                end
            end
            if ~hasPlaces && ~isempty(roiPlaces)
                places = roiPlaces;
                hasPlaces = true;
            end
            S = struct;
            tables = struct;
            validVarNames = strings(0,1);
            coordNames = {};
            coordBase = {};
            coordValues = {};
            varCoordValues = struct;
            for k = 1:numel(varnames)
                varname = string(varnames(k));
                A = obj.parent.(varname);
                varCoordNames = obj.parent.cfg.varcoords.(char(varname));
                nd = numel(varCoordNames);
                varVectors = cellfun(@(x)obj.parent.(x),varCoordNames,'UniformOutput',false);
                [~,coordIdx] = ismember(varCoordNames,obj.parent.coords);
                varPoints = points(coordIdx);
                itime = find(strcmp(varCoordNames,'timevec'),1);
                idepth = find(strcmp(varCoordNames,'depthvec'),1);

                % Time selection
                if ~isempty(itime) && ~isempty(opts.Time)
                    [timeIdx,~] = obj.parent.resolveTimeDepth(varCoordNames,varVectors,opts.Time,[]);
                    varPoints{itime} = timeIdx;
                end

                % Depth selection
                if ~isempty(opts.Depth)
                    if isempty(idepth)
                        if ~(isnumeric(opts.Depth) && isscalar(opts.Depth) && opts.Depth == 1)
                            warning('ODT:MissingDepthCoordinate', ...
                                'Variable "%s" has no depth coordinate and was excluded.',varname)
                            continue
                        end
                    else
                        [~,depthIdx] = obj.parent.resolveTimeDepth(varCoordNames,varVectors,[],opts.Depth);
                        varPoints{idepth} = depthIdx;
                    end
                end
                [values,ixlin] = extractValues(A,varVectors,varPoints,extractArgs{:});
                switch mode
                    case "points"
                        if isempty(points{1}) || isempty(points{2})
                            error('Spatial query coordinates are required in points mode.')
                        end
                        nseries = max(numel(points{1}),numel(points{2}));
                        seriesNames = "point" + (1:nseries);
                    case {"polygons"}
                        nseries = numel(ixlin);
                        seriesNames = "poly" + (1:nseries);
                    case "all"
                        seriesNames = "all";
                    otherwise
                        error('Unknown extraction mode: %s',mode)
                end

                % Places
                if ~hasPlaces
                    places = seriesNames;
                end

                % CoordVectors
                coordVectors = cell(1,nd-2);
                for d = 3:nd
                    coord = varVectors{d};
                    query = varPoints{d};
                    if isempty(query)
                        coordVectors{d-2} = coord(:);
                    else
                        if isdatetime(coord)
                            idx = dsearchn(datenum(coord(:)),datenum(query(:)));
                        elseif isduration(coord)
                            idx = dsearchn(seconds(coord(:)),seconds(query(:)));
                        else
                            idx = dsearchn(coord(:),query(:));
                        end
                        coordVectors{d-2} = coord(idx);
                    end
                end
                varCoordValues.(varname) = coordVectors;

                % Coordinates
                for d = 3:nd
                    coordName = varCoordNames{d};
                    ix = find(strcmp(coordNames,coordName),1);
                    if isempty(ix)
                        coordNames{end+1} = coordName;
                        coordBase{end+1} = obj.parent.cfg.coordsbase{ ...
                            find(strcmp(obj.parent.coords,coordName),1)};
                        coordValues{end+1} = coordVectors{d-2};
                    end
                end
                if isempty(itime)
                    time = 1;
                else
                    time = coordVectors{itime-2};
                end
                nPlaces = numel(places);
                nTime = numel(time);
                if isdatetime(time)
                    dt = days(diff(obj.parent.timevec));
                    if all(dt >= 0.5 & dt <= 1.5)
                        timeNames = string(time,'yyyyMMdd');
                    else
                        timeNames = string(time,'yyyyMM');
                    end
                else
                    timeNames = "value" + string(1:nTime);
                end

                % Tables
                timeNames = matlab.lang.makeUniqueStrings(timeNames);
                if tableMode == "series"
                    data = values.';
                    T = array2table(data,'VariableNames',cellstr(places));
                elseif tableMode == "wide"
                    if isempty(itime) && isempty(idepth)
                        T = array2table(values(:),'VariableNames',{'value'});
                    elseif ~isempty(itime) && isempty(idepth)
                        T = array2table(values);
                        T.Properties.VariableNames = cellstr(timeNames);
                    elseif isempty(itime) && ~isempty(idepth)
                        depth = coordVectors{idepth-2};
                        depthNames = compose("z%g",depth);
                        T = array2table(values);
                        T.Properties.VariableNames = cellstr(depthNames);
                    else
                        depth = coordVectors{idepth-2};
                        depthNames = compose("z%g",depth);
                        names = cellstr(repmat(timeNames(:).',1,numel(depthNames)) + "_" + repelem(depthNames(:).',nTime));
                        data = reshape(values,nPlaces,nTime*numel(depth));
                        T = array2table(data);
                        T.Properties.VariableNames = names;
                    end
                    places = places(:);
                    places = places(:);
                    T = addvars(T,places,'Before',1,'NewVariableNames',"places");
                else %tidy
                    if isempty(itime) && isempty(idepth)
                        placeData = places(:);
                        timeData = ones(nPlaces,1);
                        variableData = repmat(varname,nPlaces,1);
                        valueData = values(:);
                        T = table(placeData,timeData,variableData,valueData, ...
                            'VariableNames',{'places','time','variable','value'});
                    elseif ~isempty(itime) && isempty(idepth)
                        placeData = repmat(places(:),nTime,1);
                        timeData = repelem(time(:),nPlaces);
                        variableData = repmat(varname,nPlaces*nTime,1);
                        valueData = values(:);
                        T = table(placeData,timeData,variableData,valueData, ...
                            'VariableNames',{'places','time','variable','value'});
                    elseif isempty(itime) && ~isempty(idepth)
                        depth = coordVectors{idepth-2};
                        nDepth = numel(depth);
                        placeData = repmat(places(:),nDepth,1);
                        timeData = ones(nPlaces*nDepth,1);
                        depthData = repelem(depth(:),nPlaces);
                        variableData = repmat(varname,nPlaces*nDepth,1);
                        valueData = values(:);
                        T = table(placeData,timeData,depthData,variableData,valueData, ...
                            'VariableNames',{'places','time','depth','variable','value'});
                    else
                        depth = coordVectors{idepth-2};
                        nDepth = numel(depth);
                        placeData = repmat(places(:),nTime*nDepth,1);
                        timeData = repmat(repelem(time(:),nPlaces),nDepth,1);
                        depthData = repelem(depth(:),nPlaces*nTime);
                        depthData = depthData(:);
                        variableData = repmat(varname,nPlaces*nTime*nDepth,1);
                        valueData = values(:);
                        T = table(placeData,timeData,depthData,variableData,valueData, ...
                            'VariableNames',{'places','time','depth','variable','value'});
                    end
                end
                tables.(varname) = T;
                validVarNames(end+1,1) = varname;
            end

            % Metadata
            S.varnames = validVarNames;
            S.coords = coordNames;
            S.cfg = obj.parent.cfg;
            S.cfg.tableMode = tableMode;
            S.cfg.varnames = validVarNames;
            S.cfg.coords = coordNames;
            S.cfg.coordsbase = coordBase;
            S.cfg.index = 1:numel(validVarNames);
            S.cfg.coordindex = 1:numel(coordNames);
            S.cfg.info.operation = "extractValues";
            S.cfg.info.filetype = "tabular";
            S.cfg.filetype = "tabular";
            if tableMode == "series"
                for k = 1:numel(coordNames)
                    S.(coordNames{k}) = coordValues{k};
                end
            end
            S.roi = struct;
            S.roi.places = places;
            switch mode
                case "points"
                    lat = points{1};
                    lon = points{2};
                    if isscalar(lat) && numel(lon)>1
                        lat = repmat(lat,size(lon));
                    elseif isscalar(lon) && numel(lat)>1
                        lon = repmat(lon,size(lat));
                    end
                    S.roi.points = [lon(:),lat(:)];
                case {"polygon","polygons","poly","polys"}
                    S.roi.polygons = [points{2}(:),points{1}(:)];
                case "all"
                    S.roi.all = zeros(0,2);
            end

            % Remove empty places
            if removeEmptyPlaces
                if tableMode == "series"
                    emptyPlaces = true(size(places));
                    for k = 1:numel(validVarNames)
                        T = tables.(validVarNames(k));
                        emptyPlaces = emptyPlaces & all(ismissing(T{:,:}),1).';
                    end
                    places(emptyPlaces) = [];
                    for k = 1:numel(validVarNames)
                        name = validVarNames(k);
                        T = tables.(name);
                        T(:,emptyPlaces) = [];
                        tables.(name) = T;
                    end
                    S.roi.places = places;
                else
                    for k = 1:numel(validVarNames)
                        name = validVarNames(k);
                        T = tables.(name);
                        if tableMode == "wide"
                            ix = all(ismissing(T{:,2:end}),2);
                            T(ix,:) = [];
                        else
                            uniquePlaces = unique(T.places,'stable');
                            emptyPlaces = strings(0,1);
                            for j = 1:numel(uniquePlaces)
                                ix = T.places == uniquePlaces(j);
                                if all(ismissing(T.value(ix)))
                                    emptyPlaces(end+1,1) = uniquePlaces(j);
                                end
                            end
                            T(ismember(T.places,emptyPlaces),:) = [];
                        end
                        tables.(name) = T;
                    end
                end
            end

            % Combine
            if combine
                for k = 1:numel(validVarNames)
                    name = validVarNames(k);
                    Tk = tables.(name);
                    if tableMode == "series"
                        if k == 1
                            T = Tk;
                        else
                            if ~isequal(varCoordValues.(validVarNames(1)),varCoordValues.(name))
                                error('All variables must have the same coordinates to combine series tables.')
                            end
                            if height(T) ~= height(Tk) || ~isequal(T.Properties.VariableNames,Tk.Properties.VariableNames)
                                error('All variables must have the same observations and places to combine series tables.')
                            end
                            T = [T,Tk];
                        end
                        firstCol = width(T)-width(Tk)+1;
                        T.Properties.VariableNames(firstCol:end) = ...
                            cellstr(name + "_" + string(T.Properties.VariableNames(firstCol:end)));
                    elseif tableMode == "wide"
                        if k == 1
                            T = Tk;
                        else
                            if ~isequal(T.places,Tk.places)
                                error('All variables must have the same places to combine wide tables.')
                            end
                            Tk(:,1) = [];
                            T = [T,Tk];
                        end
                        if k == 1
                            firstCol = 2;
                        else
                            firstCol = width(T)-width(Tk)+1;
                        end
                        T.Properties.VariableNames(firstCol:end) = ...
                            cellstr(name + "_" + string(T.Properties.VariableNames(firstCol:end)));
                    else
                        if ~ismember("depth",string(Tk.Properties.VariableNames))
                            Tk.depth = NaN(height(Tk),1);
                        end
                        Tk = Tk(:,{'places','time','depth','variable','value'});
                        if k == 1
                            T = Tk;
                        else
                            T = [T;Tk];
                        end
                    end
                end
                S.combined = T;
            else
                for k = 1:numel(validVarNames)
                    name = validVarNames(k);
                    S.(name) = tables.(name);
                end
            end
            od = oceanData.build(S);
        end

        % Crop
        function od = crop(obj,varnames,selectors)
            arguments
                obj
                varnames = obj.parent.varnames
                selectors = []
            end

            if isempty(selectors)
                selectors = varnames;
                varnames = obj.parent.varnames;
            end

            if ischar(varnames) || isstring(varnames)
                varnames = cellstr(varnames);
            end

            vectors = cell(size(obj.parent.coords));
            for k = 1:numel(obj.parent.coords)
                vectors{k} = obj.parent.(obj.parent.coords{k});
            end

            S = struct;
            for k = 1:numel(varnames)
                name = varnames{k};
                if k == 1
                    [S.(name),vectorsCrop] = cropGrid(obj.parent.(name),vectors,selectors);
                    for j = 1:numel(obj.parent.coords)
                        S.(obj.parent.coords{j}) = vectorsCrop{j};
                    end
                else
                    S.(name) = cropGrid(obj.parent.(name),vectors,selectors);
                end
            end

            if isprop(obj.parent,"places")
                S.places = obj.parent.places;
            end
            newCfg = obj.parent.updateCfg(S,varnames,"crop");
            od = oceanData(S,newCfg);
        end

        %EOFs
        function od = eof(obj,varname,nModes,options)
            arguments
                obj
                varname
                nModes = []
                options.Depth = []
            end
            data = obj.parent.(varname);
            if ndims(data) == 4
                if isempty(options.Depth)
                    error('A depth level must be specified for 4-D variables.')
                end
                [~,depthIdx] = obj.parent.resolveTimeDepth(obj.parent.coords, ...
                    cellfun(@(c)obj.parent.(c),obj.parent.coords,'UniformOutput',false), ...
                    [],options.Depth);
                data = squeeze(data(:,:,:,depthIdx));
            elseif ndims(data) ~= 3
                error('EOF analysis requires a 3-D or 4-D variable.')
            elseif ~isempty(options.Depth)
                error('Depth can only be specified for 4-D variables.')
            end
            if isempty(nModes)
                [eofMaps,pctimesers,expVar] = eofAnalysis(data,[],obj.parent.latvec);
            else
                [eofMaps,pctimesers,expVar] = eofAnalysis(data,nModes,obj.parent.latvec);
            end
            nModes = size(eofMaps,3);
            pc = array2table(pctimesers.');
            pc = addvars(pc,obj.parent.timevec,'Before',1,'NewVariableNames',"timevec");
            pc.Properties.VariableNames(2:end) = "Mode"+string(1:nModes);
            S.latvec = obj.parent.latvec;
            S.lonvec = obj.parent.lonvec;
            S.modevec = 1:nModes;
            S.timevec = obj.parent.timevec;
            S.eofMaps = eofMaps;
            S.pc = pc;
            S.expVar = expVar;
            cfg.filetype = "memory";
            cfg.coords = {'latvec','lonvec','modevec','timevec'};
            cfg.coordsbase = {'lat','lon','mode','time'};
            cfg.varnames = {'eofMaps','pc','expVar'};
            cfg.varcoords.eof = {'latvec','lonvec','modevec'};
            cfg.varcoords.expVar = {'modevec'};
            cfg.index = 1:3;
            cfg.info.filename = "";
            cfg.info.filetype = cfg.filetype;
            cfg.info.varnames = cfg.varnames;
            cfg.info.coords = cfg.coords;
            cfg.info.coordsbase = cfg.coordsbase;
            cfg.info.nvars = 3;
            cfg.info.ncoords = 4;
            cfg.info.size = [];
            cfg.info.ndims = 4;
            cfg.lonref = [];
            od = oceanData(S,cfg);
        end


    end
end
