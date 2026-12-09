classdef oceanDataStats < handle
    properties (SetAccess = private, Hidden)
        parent
    end
    methods
        function obj = oceanDataStats(parent)
            obj.parent = parent;
        end

        % BasicStats
        function result = basicStats(obj,varname,options)
            arguments
                obj
                varname = []
                options.Stat = "mean"
                options.Layers = []
                options.Depth = []
                options.Time = []
            end
            if isempty(varname)
                varname = obj.parent.varnames{1};
            end
            data = obj.parent.(varname);
            if isfield(obj.parent.cfg,'varcoords') && isfield(obj.parent.cfg.varcoords,varname)
                coordNames = obj.parent.cfg.varcoords.(varname);
            else
                coordNames = obj.parent.cfg.coords;
            end
            if ndims(data) == 4
                if ~isempty(options.Depth)
                    [~,depthIdx] = obj.parent.resolveTimeDepth(coordNames, ...
                        cellfun(@(c)obj.parent.(c),coordNames,'UniformOutput',false),[],options.Depth);
                    dims = [3 4];
                    indices = {options.Layers,depthIdx};
                elseif ~isempty(options.Time)
                    [timeIdx,~] = obj.parent.resolveTimeDepth(coordNames, ...
                        cellfun(@(c)obj.parent.(c),coordNames,'UniformOutput',false),options.Time,[]);
                    dims = [3 4];
                    indices = {timeIdx,options.Layers};
                else
                    dims = 3;
                    indices = options.Layers;
                end
            elseif ndims(data) == 3
                if ~isempty(options.Depth) || ~isempty(options.Time)
                    error('Depth and Time options require 4-D data.')
                end
                dims = 3;
                indices = options.Layers;
            else
                error('basicStats requires 3-D or 4-D data.')
            end
            if isempty(indices) || (iscell(indices) && any(cellfun(@isempty,indices)))
                indices = [];
            end
            if isscalar(dims) && iscell(indices)
                indices = indices{1};
            end
            result = basicStats(data,dims,Stat=options.Stat,Indices=indices);
        end

        % GroupStats
        function [gstats,ixall,ixgrp] = groupStats(obj,varnames,grps,options)
            arguments
                obj
                varnames = []
                grps = []
                options.Stat = "mean"
            end
            if isempty(grps)
                grps = varnames;
                varnames = [];
            end
            if isempty(varnames)
                varnames = obj.parent.varnames;
            elseif ischar(varnames) || isstring(varnames)
                varnames = cellstr(varnames);
            end
            varnames = varnames(:);
            if isscalar(varnames)
                varname = varnames{1};
                data = obj.parent.(varname);
                if ~isequal(size(data),size(grps))
                    error('Data and grouping arrays must have the same size.')
                end
                [gstats,ixall,ixgrp] = groupStats(grps(:),data(:),options.Stat);
            else
                gstats = struct;
                ixall = struct;
                ixgrp = struct;
                for k = 1:numel(varnames)
                    varname = varnames{k};
                    data = obj.parent.(varname);
                    if ~isequal(size(data),size(grps))
                        error('Data and grouping arrays must have the same size.')
                    end
                    [gstats.(varname),ixall.(varname),ixgrp.(varname)] = ...
                        groupStats(grps(:),data(:),options.Stat);
                end
            end
        end


    end
end
