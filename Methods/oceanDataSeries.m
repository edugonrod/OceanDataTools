classdef oceanDataSeries < handle
    properties (SetAccess = private, Hidden)
        parent
    end
    methods
        function obj = oceanDataSeries(parent)
            obj.parent = parent;
        end

        % Interpolate
        function T = interpolate(obj,depthvec,varnames,options)
            arguments
                obj
                depthvec
                varnames = {}
                options.Method = "spline"
                options.Time = []
                options.Depth = []
            end
            if isempty(varnames)
                varnames = obj.parent.varnames;
            end
            if ischar(varnames) || isstring(varnames)
                varnames = cellstr(varnames);
            end
            data = obj.parent.data;
            if ~isempty(options.Time)
                coords = {'timevec'};
                coordValues = {unique(data.timevec)};
                [timeIdx,~] = obj.parent.resolveTimeDepth(coords,coordValues,options.Time,[]);
                timeValues = coordValues{1};
                data = data(ismember(data.timevec,timeValues(timeIdx)),:);
            end
            if ~isempty(options.Depth)
                data = data(options.Depth,:);
            end
            T = table(depthvec(:),'VariableNames',{'depthvec'});
            for k = 1:numel(varnames)
                varname = varnames{k};
                values = interp1(data.depthvec,data.(varname),depthvec,options.Method);
                T.(varname) = values(:);
            end
        end


    end
end
