classdef oceanDataGeo < handle
    properties (SetAccess = private, Hidden)
        parent
    end
    methods
        function obj = oceanDataGeo(parent)
            obj.parent = parent;
        end

        % ROI
        function out = roi(obj,polygons,options)
            arguments
                obj
                polygons = []
                options.Type (1,1) string {mustBeMember(options.Type,["mask","polygons","points"])} = "mask"
                options.Source (1,1) string {mustBeMember(options.Source,["interactive","roi"])} = "interactive"
                options.nRois (1,1) double {mustBePositive} = Inf
                options.ocean (1,1) logical = true
                options.res (1,1) string {mustBeMember(options.res,["c","l","i","h","f"])} = "h"
                options.masktype (1,1) string {mustBeMember(options.masktype,["zeros","nans","logical"])} = "logical"
                options.maskmode (1,1) string {mustBeMember(options.maskmode,["merged","split","groups"])} = "merged"
                options.reducetol (1,1) double = 0
                options.AddToOD (1,1) logical = false
                options.ApplyToData (1,1) logical = false
            end

            if options.ApplyToData && options.Type ~= "mask"
                warning('ApplyToData is only available for Type="mask". The option will be ignored.')
                options.ApplyToData = false;
            end

            % Normalize input geometry
            if ~isempty(polygons)
                if iscell(polygons) && numel(polygons) == 2
                    % Latitude and longitude cell
                elseif isnumeric(polygons) && ismatrix(polygons) && size(polygons,2) == 2
                    polygons = {polygons(:,1),polygons(:,2)};
                elseif istable(polygons) && all(ismember(["lat","lon"],string(polygons.Properties.VariableNames)))
                    polygons = {polygons.lat,polygons.lon};
                else
                    error('Input must be a two-element cell, an Nx2 numeric matrix, or a table with lat and lon variables.')
                end
            end

            % Get geometry
            if options.Source == "roi"
                if ~isprop(obj.parent,'roi') || ~isfield(obj.parent.roi,'polygons')
                    error('No stored polygons found in obj.parent.roi.')
                end
                polygons = {obj.parent.roi.polygons.lats,obj.parent.roi.polygons.lons};
            elseif isempty(polygons)
                fig = get(groot,'CurrentFigure');
                closeFigure = isempty(fig) || isempty(fig.CurrentAxes);
                if closeFigure
                    fig = figure;
                    obj.parent.graphics.map();
                end
                switch options.Type
                    case {"mask","polygons"}
                        if isinf(options.nRois)
                            options.nRois = 1;
                        end
                        polys = createGeoPolygons(options.nRois);
                        polygons = {polys(:,2),polys(:,1)};
                    case "points"
                        ax = fig.CurrentAxes;
                        lat = [];
                        lon = [];
                        h = gobjects(0);
                        oldPointer = fig.Pointer;
                        fig.Pointer = "crosshair";
                        while true
                            w = waitforbuttonpress;
                            if w == 1
                                if double(fig.CurrentCharacter) == 13
                                    break
                                elseif double(fig.CurrentCharacter) == 27
                                    delete(h(isvalid(h)));
                                    error("Point selection cancelled.")
                                end
                            else
                                switch fig.SelectionType
                                    case "normal"
                                        cp = ax.CurrentPoint;
                                        h(end+1) = drawpoint(ax,"Position",cp(1,1:2),"Color",'k');
                                        if numel(h) >= options.nRois
                                            break
                                        end
                                    case "alt"
                                        break
                                end
                            end
                        end
                        fig.Pointer = oldPointer;
                        if ~isempty(h)
                            lat = arrayfun(@(p) p.Position(2),h)';
                            lon = arrayfun(@(p) p.Position(1),h)';
                            delete(h);
                        end
                        polygons = {lat,lon};
                end
                if closeFigure && isvalid(fig)
                    close(fig);
                end
            end

            % Process geometry
            if options.Type ~= "points" && options.ocean
                [latpoly,lonpoly] = createOceanPolygon(polygons,options.res);
                polygons = {latpoly,lonpoly};
            end

            % Generate output
            switch options.Type
                case "mask"
                    masktype = options.masktype;
                    if masktype == "logical"
                        masktype = "zeros";
                    end
                    [mask,in] = polygonsToMask({obj.parent.latvec,obj.parent.lonvec},polygons,reducetol=options.reducetol,masktype=masktype,maskmode=options.maskmode);
                    if options.masktype == "logical" && options.maskmode ~= "groups"
                        out = in;
                    else
                        out = mask;
                    end
                    if options.AddToOD || options.ApplyToData
                        if options.maskmode ~= "merged"
                            error('Adding or applying a mask requires maskmode="merged".')
                        end
                        if ~ismatrix(in)
                            roiMask = any(in,3);
                        else
                            roiMask = in;
                        end
                        storedData = roiMask;
                    end
                case "polygons"
                    out = table(polygons{1}(:),polygons{2}(:),VariableNames=["lats","lons"]);
                    storedData = out;
                case "points"
                    out = table(polygons{1}(:),polygons{2}(:),VariableNames=["lats","lons"]);
                    storedData = out;
            end

            % Store in oceanData
            if options.AddToOD
                obj.addRoi(storedData,Type=options.Type,Replace=true)
            end

            % Apply mask to data
            if options.ApplyToData
                if options.Type ~= "mask"
                    error('ApplyToData is only available for Type="mask".')
                end
                for k = 1:numel(obj.parent.varnames)
                    name = obj.parent.varnames{k};
                    data = obj.parent.(name);
                    if isnumeric(data) && isfloat(data) && ndims(data) >= 2 && ...
                            size(data,1) == size(roiMask,1) && size(data,2) == size(roiMask,2)
                        if ismatrix(data)
                            data(~roiMask) = NaN;
                        else
                            maskExpanded = repmat(roiMask,[1,1,size(data,3:ndims(data))]);
                            data(~maskExpanded) = NaN;
                        end
                        obj.parent.(name) = data;
                    end
                end
            end
        end

        % Add existing ROI data
        function addRoi(obj,variable,options)
            arguments
                obj
                variable
                options.Places string = string.empty(0,1)
                options.Replace (1,1) logical = false
                options.Type (1,1) string {mustBeMember(options.Type,["mask","polygons","points"])} = "mask"
            end

            % Validate and normalize input
            switch options.Type
                case "mask"
                    if ~ismatrix(variable) || ~(isnumeric(variable) || islogical(variable))
                        error('A mask must be a numeric or logical matrix.')
                    end
                    for k = 1:numel(obj.parent.varnames)
                        name = obj.parent.varnames{k};
                        data = obj.parent.(name);
                        if ~isequal(size(variable),size(data,[1,2]))
                            error('Mask dimensions must match the first two dimensions of variable "%s".',name)
                        end
                    end
                    roiData = variable;

                case {"polygons","points"}
                    if iscell(variable) && numel(variable) == 2
                        lats = variable{1};
                        lons = variable{2};
                    elseif isnumeric(variable) && ismatrix(variable) && size(variable,2) == 2
                        lats = variable(:,1);
                        lons = variable(:,2);
                    elseif istable(variable) && width(variable) == 2
                        lats = variable{:,1};
                        lons = variable{:,2};
                    else
                        error('Input must be a two-element cell, an Nx2 numeric matrix, or a two-column table.')
                    end
                    if ~isnumeric(lats) || ~isnumeric(lons) || numel(lats) ~= numel(lons)
                        error('Latitude and longitude must be numeric and have the same number of elements.')
                    end
                    roiData = table(lats(:),lons(:),VariableNames=["lats","lons"]);
            end

            % Validate places
            places = options.Places(:);
            if ~isempty(places)
                if options.Type == "mask"
                    error('Places cannot be assigned to a mask ROI.')
                end
                if any(ismissing(places) | strlength(places) == 0)
                    error('Places must contain nonempty names.')
                end
                if options.Type == "points" && numel(places) ~= numel(lats)
                    error('The number of places must match the number of points.')
                end
                if options.Type == "polygons"
                    [xsplit,ysplit] = polysplit(lons(:),lats(:));
                    if numel(places) ~= numel(xsplit)
                        error('The number of places must match the number of polygons.')
                    end
                end
            end

            % Store in oceanData
            if isprop(obj.parent,'roi')
                if ~isstruct(obj.parent.roi)
                    error('The oceanData property "roi" must be a structure.')
                end
                storedRoi = obj.parent.roi;
                if isfield(storedRoi,options.Type) && ~options.Replace
                    warning('ROI type "%s" already exists. Use Replace=true to overwrite it.',options.Type)
                    return
                end
            else
                storedRoi = struct();
                addprop(obj.parent,'roi');
            end
            storedRoi.(options.Type) = roiData;
            if options.Replace && isfield(storedRoi,'places')
                storedRoi = rmfield(storedRoi,'places');
            end
            if ~isempty(places)
                storedRoi.places = places;
            end
            obj.parent.roi = storedRoi;

        end

        function rmfield(obj,fields)
            if ~isfield(obj.parent.roi,fields)
                error('ROI field does not exist.')
            end
            obj.parent.roi = rmfield(obj.parent.roi,fields);
        end

        % oceanpolygon
        function [latpoly,lonpoly] = oceanPolygon(obj,polygons,options)
            arguments
                obj
                polygons (1,2) cell
                options.res (1,1) string {mustBeMember(options.res,["c","l","i","h","f"])} = "h"
            end
            [latpoly,lonpoly] = createOceanPolygon(polygons,options.res);
        end

        % inpolygons
        function in = inPolygons(obj, polygons, options)
            arguments
                obj
                polygons (1,2) cell
                options.maskmode (1,1) string {mustBeMember(options.maskmode, ["merged", "split", "groups"])} = "split"
            end
            in = inpolygons({obj.parent.latvec, obj.parent.lonvec}, polygons);
            switch options.maskmode
                case "merged"
                    in = any(in, 3);
                case "groups"
                    groups = zeros(size(in, [1, 2]));
                    for k = 1:size(in, 3)
                        groups(in(:, :, k) & groups == 0) = k;
                    end
                    in = groups;
            end
        end


    end
end
