classdef oceanDataTransform < handle
    properties (SetAccess = private, Hidden)
        parent
    end

    methods
        function obj = oceanDataTransform(parent)
            obj.parent = parent;
        end

        % Climatologies
        function od = climatology(obj,varnames,options)
            arguments
                obj
                varnames = obj.parent.varnames
                options.Type (1,1) string = "monthly"
                options.Depth double = []
                options.Statistic (1,1) string = "mean"
                options.MinSamples (1,1) double = 1
            end
            od = obj.getClimAnom("clim",varnames,Type=options.Type,Depth=options.Depth,Statistic=options.Statistic,MinSamples=options.MinSamples);
        end

        % Anomalies
        function od = anomaly(obj,varnames,options)
            arguments
                obj
                varnames = obj.parent.varnames
                options.Type (1,1) string = "monthly"
                options.Depth double = []
                options.Statistic (1,1) string = "mean"
                options.MinSamples (1,1) double = 1
            end
            od = obj.getClimAnom("anom",varnames,Type=options.Type,Depth=options.Depth,Statistic=options.Statistic,MinSamples=options.MinSamples);
        end

        % ResampleTime
        function od = resampleTime(obj,varnames,tdwn,varargin)
            if nargin<3 || isempty(varnames)
                varnames = obj.parent.varnames;
            end
            if ischar(varnames) || isstring(varnames)
                varnames = cellstr(varnames);
            end
            S = struct;
            for k = 1:numel(obj.parent.coords)
                name = obj.parent.coords{k};
                S.(name) = obj.parent.(name);
            end
            for k = 1:numel(varnames)
                name = varnames{k};
                [S.(name),timevec] = resampleTime(obj.parent.(name),obj.parent.timevec,tdwn,varargin{:});
            end
            if isprop(obj.parent,"places")
                S.places = obj.parent.places;
            end
            S.timevec = timevec;
            newCfg = obj.parent.updateCfg(S,varnames,"resampleTime");
            od = oceanData(S,newCfg);
            if isprop(obj.parent,"roi")
                addprop(od,"roi");
                od.roi = obj.parent.roi;
            end
        end

        % ResampleSpace
        function od = resampleSpace(obj,target,options)
            arguments
                obj
                target = []
                options.Size = []
                options.Resolution double = []
                options.Variables string = ""
                options.Units (1,1) string {mustBeMember(options.Units,["km","degrees"])} = "degrees"
                options.Method (1,1) string {mustBeMember(options.Method,["linear","nearest"])} = "linear"
            end

            hasTarget = ~isempty(target);
            hasSize = ~isempty(options.Size);
            hasResolution = ~isempty(options.Resolution);
            if sum([hasTarget, hasSize, hasResolution]) ~= 1
                error('Specify only one of target, Size, or Resolution.')
            end

            if hasTarget
                if isa(target,'oceanData')
                    latvec = target.latvec(:);
                    lonvec = target.lonvec(:);
                elseif iscell(target) && numel(target) == 2
                    latvec = target{1}(:);
                    lonvec = target{2}(:);
                else
                    error('Target must be an oceanData object or {latvec, lonvec}.')
                end
                if ~isnumeric(latvec) || ~isnumeric(lonvec) || ...
                        isempty(latvec) || isempty(lonvec) || ...
                        any(~isfinite(latvec)) || any(~isfinite(lonvec))
                    error('Target coordinates must be nonempty finite numeric vectors.')
                end
                if any(diff(latvec) <= 0) || any(diff(lonvec) <= 0)
                    error('Target coordinates must be strictly increasing.')
                end
            end
            src = obj.parent;

            % Size
            if hasSize
                if ~ismember(numel(options.Size),[1,2]) || any(~isfinite(options.Size)) || ...
                        any(options.Size < 2) || any(options.Size ~= fix(options.Size))
                    error('Size must contain two integers greater than or equal to 2.')
                end
                if isscalar(options.Size)
                    options.Size = [options.Size, options.Size];
                end
                destLimits = src.cfg.limits;
                latvec = linspace(destLimits.lat(1),destLimits.lat(2),options.Size(1))';
                lonvec = linspace(destLimits.lon(1),destLimits.lon(2),options.Size(2))';
            end

            % Resolution
            if hasResolution
                resolution = options.Resolution(:)';
                if ~ismember(numel(resolution),[1,2]) || ...
                        any(~isfinite(resolution)) || any(resolution <= 0)
                    error('Resolution must be a positive scalar or a two-element vector.')
                end
                if isscalar(resolution)
                    resolution = [resolution, resolution];
                end
            end

            %Grid
            if hasResolution
                destLimits = src.cfg.limits;
                if options.Units == "km"
                    latCenter = mean(destLimits.lat);
                    lonCenter = mean(destLimits.lon);
                    latDist = geoDistance([destLimits.lat(1); destLimits.lat(2)],[lonCenter; lonCenter]);
                    lonDist = geoDistance([latCenter; latCenter],[destLimits.lon(1); destLimits.lon(2)]);
                    latDist = latDist(end);
                    lonDist = lonDist(end);
                    nlat = ceil(latDist / resolution(1)) + 1;
                    nlon = ceil(lonDist / resolution(2)) + 1;
                else
                    nlat = ceil(diff(destLimits.lat) / resolution(1)) + 1;
                    nlon = ceil(diff(destLimits.lon) / resolution(2)) + 1;
                end
                latvec = linspace(destLimits.lat(1),destLimits.lat(2),nlat)';
                lonvec = linspace(destLimits.lon(1),destLimits.lon(2),nlon)';
            end

            % Select variables
            if isempty(options.Variables) || all(strlength(options.Variables) == 0)
                varnames = src.varnames;
            else
                varnames = cellstr(options.Variables);
            end
            if ~all(ismember(varnames,src.varnames))
                error('One or more selected variables do not exist in the source object.')
            end

            % Validate source coordinates
            if ~all(ismember({'latvec','lonvec'},src.coords))
                error('Source object must contain latitude and longitude coordinates.')
            end
            if ~isfield(src.cfg,'limits') || ...
                    ~isfield(src.cfg.limits,'lat') || ~isfield(src.cfg.limits,'lon')
                error('Source object must contain latitude and longitude limits in cfg.limits.')
            end
            if any(diff(src.latvec) <= 0) || any(diff(src.lonvec) <= 0)
                error('Source coordinates must be strictly increasing.')
            end

            % Destination limits
            if hasTarget
                destLimits.lat = [latvec(1), latvec(end)];
                destLimits.lon = [lonvec(1), lonvec(end)];
            end

            % Check destination limits
            latTol = median(diff(src.latvec));
            lonTol = median(diff(src.lonvec));
            latInside = destLimits.lat(1) >= src.cfg.limits.lat(1) - latTol && ...
                destLimits.lat(2) <= src.cfg.limits.lat(2) + latTol;
            lonInside = destLimits.lon(1) >= src.cfg.limits.lon(1) - lonTol && ...
                destLimits.lon(2) <= src.cfg.limits.lon(2) + lonTol;
            if ~latInside || ~lonInside
                warning('ODT:resampleSpace:OutOfBounds','Destination grid extends beyond the source domain. Values outside the source domain will be NaN.')
            end

            % Destination grid
            [latq,lonq] = ndgrid(latvec,lonvec);

            % Copy coordinates
            S = struct;
            for k = 1:numel(src.coords)
                name = src.coords{k};
                if strcmp(name,'latvec')
                    S.(name) = latvec;
                elseif strcmp(name,'lonvec')
                    S.(name) = lonvec;
                else
                    S.(name) = src.(name);
                end
            end

            % Resample selected variables
            for k = 1:numel(varnames)
                name = varnames{k};
                data = src.(name);
                sz = size(data);
                data = reshape(data,sz(1),sz(2),[]);
                result = nan(numel(latvec),numel(lonvec),size(data,3),'like',data);
                for j = 1:size(data,3)
                    F = griddedInterpolant({src.latvec,src.lonvec},data(:,:,j),char(options.Method),'none');
                    result(:,:,j) = F(latq,lonq);
                end
                S.(name) = reshape(result,[numel(latvec),numel(lonvec),sz(3:end)]);
            end

            % Copy geographic metadata
            if isprop(src,"places")
                S.places = src.places;
            end
            if isprop(src,"roi")
                roi = src.roi;
                if isstruct(roi) && isfield(roi,"mask")
                    roi = rmfield(roi,"mask");
                    warning('ODT:resampleSpace:ROIMaskNotCopied', ...
                        'The ROI mask was not copied because it corresponds to the original spatial grid.')
                end
            end

            % Create output object
            newCfg = src.updateCfg(S,varnames,"resampleSpace");
            newCfg.limits.lat = destLimits.lat;
            newCfg.limits.lon = destLimits.lon;
            od = oceanData(S,newCfg);
            if exist("roi","var")
                addprop(od,"roi");
                od.roi = roi;
            end
        end

        % ResampleDepth
        function od = resampleDepth(obj,varnames,targetDepth,options)
            arguments
                obj
                varnames = []
                targetDepth = []
                options.Method (1,1) string {mustBeMember(options.Method,["linear","nearest"])} = "linear"
            end
            if isempty(targetDepth)
                error('Target depth levels must be specified.')
            end
            if ~isnumeric(targetDepth) || ~isreal(targetDepth) || any(~isfinite(targetDepth))
                error('Target depths must contain finite real numeric values.')
            end
            src = obj.parent;

            % Select variables
            if isempty(varnames)
                varnames = src.varnames;
            elseif ischar(varnames) || isstring(varnames)
                varnames = cellstr(varnames);
            end
            if ~all(ismember(varnames,src.varnames))
                error('One or more selected variables do not exist in the source object.')
            end

            % Validate source object
            if strcmp(src.cfg.filetype,"tabular")
                error('Tabular objects are not supported.')
            end
            if ~ismember('depthvec',src.coords)
                error('The source object must contain depth coordinates.')
            end
            if ~isnumeric(src.depthvec) || ~isreal(src.depthvec) || any(~isfinite(src.depthvec))
                error('Source depth coordinates must contain finite real numeric values.')
            end
            if numel(src.depthvec) < 2
                error('Source depth coordinates must contain at least two levels.')
            end

            % Select target depth levels
            if isscalar(targetDepth)
                if ~isfinite(targetDepth) || targetDepth < 1 || targetDepth ~= fix(targetDepth)
                    error('The number of target depth levels must be a positive integer.')
                end
                targetDepth = interp1(1:numel(src.depthvec),src.depthvec(:), ...
                    linspace(1,numel(src.depthvec),targetDepth))';
            else
                targetDepth = targetDepth(:);
            end

            if any(diff(src.depthvec) <= 0) || any(diff(targetDepth) <= 0)
                error('Depth coordinates must be strictly increasing.')
            end
            depthDim = find(strcmp(src.coords,'depthvec'));
            % Copy coordinates
            S = struct;
            for k = 1:numel(src.coords)
                name = src.coords{k};
                if strcmp(name,'depthvec')
                    S.(name) = targetDepth;
                else
                    S.(name) = src.(name);
                end
            end
            % Resample selected variables
            srcDepth = src.depthvec(:);
            nSource = numel(srcDepth);
            nTarget = numel(targetDepth);
            if options.Method == "nearest"
                sourceIdx = interp1(srcDepth,1:nSource,targetDepth,"nearest",NaN);
            end
            for k = 1:numel(varnames)
                name = varnames{k};
                data = src.(name);
                if ndims(data) < depthDim || size(data,depthDim) ~= nSource
                    S.(name) = data;
                    continue
                end
                outSize = size(data);
                outSize(depthDim) = nTarget;
                result = nan(outSize,'like',data);
                sourceSubs = repmat({':'},1,ndims(data));
                targetSubs = sourceSubs;
                if options.Method == "nearest"
                    for j = 1:nTarget
                        if isnan(sourceIdx(j))
                            continue
                        end
                        sourceSubs{depthDim} = sourceIdx(j);
                        targetSubs{depthDim} = j;
                        result(targetSubs{:}) = data(sourceSubs{:});
                    end
                else
                    for j = 1:nTarget
                        z = targetDepth(j);
                        if z < srcDepth(1) || z > srcDepth(end)
                            continue
                        end
                        upperIdx = find(srcDepth >= z,1);
                        if srcDepth(upperIdx) == z
                            lowerIdx = upperIdx;
                            weight = 0;
                        else
                            lowerIdx = upperIdx - 1;
                            weight = (z - srcDepth(lowerIdx)) / (srcDepth(upperIdx) - srcDepth(lowerIdx));
                        end
                        sourceSubs{depthDim} = lowerIdx;
                        targetSubs{depthDim} = j;
                        lowerData = data(sourceSubs{:});
                        if lowerIdx == upperIdx
                            result(targetSubs{:}) = lowerData;
                        else
                            sourceSubs{depthDim} = upperIdx;
                            upperData = data(sourceSubs{:});
                            result(targetSubs{:}) = lowerData + (upperData - lowerData) .* weight;
                        end
                    end
                end
                S.(name) = result;
            end
            if isprop(obj.parent,"places")
                S.places = obj.parent.places;
            end
            % Create output object
            newCfg = src.updateCfg(S,varnames,"resampleDepth");
            if isfield(newCfg,'limits') && isfield(newCfg.limits,'depth')
                newCfg.limits.depth = [min(targetDepth),max(targetDepth)];
            end
            od = oceanData(S,newCfg);
            if isprop(obj.parent,"roi")
                addprop(od,"roi");
                od.roi = obj.parent.roi;
            end
        end


        % Find Bad Candidates
        function candidates = findBadCandidates(obj,varname,minDataPercent)
            arguments
                obj
                varname (1,1) string
                minDataPercent (1,1) double {mustBeGreaterThanOrEqual(minDataPercent,0), ...
                    mustBeLessThanOrEqual(minDataPercent,100)} = 1
            end

            if ~ismember(varname,obj.parent.varnames)
                error('Variable "%s" does not exist in the source object.',varname)
            end

            data = obj.parent.(varname);
            if ~isnumeric(data)
                error('Selected variable must contain numeric data.')
            end
            ndata = nnz(isfinite(data));
            data = data(isentire(data));
            if isempty(data)
                candidates = table(zeros(0,1),zeros(0,1),zeros(0,1), ...
                    false(0,1),'VariableNames', ...
                    {'Value','Count','Frequency','Recommended'});
                return
            end
            [values,~,index] = unique(data);
            counts = accumarray(index,1);
            [counts,order] = sort(counts,'descend');
            values = values(order);
            frequency = counts / ndata * 100;
            keep = frequency >= minDataPercent;
            values = values(keep);
            counts = counts(keep);
            frequency = frequency(keep);
            if isempty(counts)
                candidates = table(zeros(0,1),zeros(0,1),zeros(0,1), ...
                    false(0,1),'VariableNames', ...
                    {'Value','Count','Frequency','Recommended'});
                return
            end
            recommended = counts == counts(1);
            candidates = table(values,counts,frequency,recommended, ...
                'VariableNames',{'Value','Count','Frequency','Recommended'});
        end

        % Replace Values
        function replaceValues(obj,varname,old,news,options)
            arguments
                obj
                varname (1,1) string
                old (1,:) double
                news (1,:) double
                options.Type (1,1) string {mustBeMember(options.Type,["value","range"])} = "value"
            end

            src = obj.parent;
            if ~ismember(varname,src.varnames)
                error('Variable "%s" does not exist in the source object.',varname)
            end
            data = src.(varname);
            if ~isnumeric(data)
                error('Selected variable must contain numeric data.')
            end

            % Replace values
            switch options.Type
                case "value"
                    if numel(old) ~= numel(news)
                        error('OLD and NEWS must have the same number of elements.')
                    end
                    for k = 1:numel(old)
                        if isnan(old(k))
                            data(isnan(data)) = news(k);
                        else
                            data(data == old(k)) = news(k);
                        end
                    end
                case "range"
                    if numel(old) ~= 2 || numel(news) ~= 1
                        error('For range replacement, OLD must contain two limits and NEWS one value.')
                    end
                    if old(1) > old(2)
                        error('The lower limit in OLD must not exceed the upper limit.')
                    end
                    idx = data >= old(1) & data <= old(2);
                    data(idx) = news;
            end

            % Update source object
            src.(varname) = data;
        end

        %RotateCoords
        function [latRot,lonRot] = rotateCoords(obj,theta)
            [lonGrid,latGrid] = meshgrid(obj.parent.lonvec,obj.parent.latvec);
            [latRot,lonRot] = rotateCoords(latGrid,lonGrid,theta);
        end
    end

    %Private methods
    methods (Access = private)
        % Climatology and Anomaly
        function od = getClimAnom(obj,calcType,varnames,options)
            arguments
                obj
                calcType (1,1) string
                varnames
                options.Type (1,1) string
                options.Depth double = []
                options.Statistic (1,1) string = "mean"
                options.MinSamples (1,1) double = 1
            end

            if ischar(varnames) || isstring(varnames)
                varnames = cellstr(varnames);
            end

            if isempty(varnames)
                varnames = obj.parent.varnames;
            end

            % Tabular data
            if strcmpi(obj.parent.cfg.filetype,'tabular')
                S = struct;
                for k = 1:numel(obj.parent.coords)
                    name = obj.parent.coords{k};
                    S.(name) = obj.parent.(name);
                end
                for k = 1:numel(varnames)
                    name = varnames{k};
                    T = obj.parent.(name);
                    data = T{:,:};
                    if strcmpi(calcType,"clim")
                        [result,~,stats] = getClimatology(data,obj.parent.timevec,options.Type,Statistic=options.Statistic,MinSamples=options.MinSamples);
                        S.(name) = array2table(result,'VariableNames',T.Properties.VariableNames);
                        S.timevec = stats.timeunit;
                    else
                        [~,result] = getClimatology(data,obj.parent.timevec,options.Type,Statistic=options.Statistic,MinSamples=options.MinSamples);
                        S.(name) = array2table(result,'VariableNames',T.Properties.VariableNames);
                    end
                end
                newCfg = obj.parent.cfg;
                newCfg.varnames = varnames;
                newCfg.index = 1:numel(varnames);
                if isprop(obj.parent,"places")
                    S.places = obj.parent.places;
                end
                S.varnames = varnames;
                S.coords = obj.parent.coords;
                S.cfg = newCfg;
                od = oceanData.build(S);
                return
            end

            % Spatial data
            S = struct;
            for k = 1:numel(obj.parent.coords)
                name = obj.parent.coords{k};
                S.(name) = obj.parent.(name);
            end

            depthIdx = options.Depth;
            if ~isempty(depthIdx)
                if any(depthIdx < 1 | depthIdx > numel(obj.parent.depthvec) | depthIdx ~= fix(depthIdx))
                    error('Depth indices must be valid integer indices.')
                end
                S.depthvec = obj.parent.depthvec(depthIdx);
            end

            for k = 1:numel(varnames)
                name = varnames{k};
                data = obj.parent.(name);
                if ~isempty(depthIdx) && ndims(data) == 4
                    data = data(:,:,:,depthIdx);
                end
                if strcmpi(calcType,"clim")
                    [S.(name),~,stats] = getClimatology(data,obj.parent.timevec,options.Type,Statistic=options.Statistic,MinSamples=options.MinSamples);
                else
                    [~,S.(name)] = getClimatology(data,obj.parent.timevec,options.Type,Statistic=options.Statistic,MinSamples=options.MinSamples);
                end
            end
            if strcmpi(calcType,"clim")
                S.timevec = stats.timeunit;
            else
                S.timevec = obj.parent.timevec;
            end

            % ROI data
            newCfg = obj.parent.updateCfg(S,varnames,calcType);
            od = oceanData(S,newCfg);
            if isprop(obj.parent,"roi")
                addprop(od,"roi");
                od.roi = obj.parent.roi;
            end
        end
    end

end
