function out = readOceanTabular(cfg)
%READOCEANTABULAR Read tabular oceanographic data.
%
%   Syntax
%       out = readOceanTabular(cfg)
%
%   Description
%       Reads an oceanographic dataset stored in a tabular file and
%       organizes its contents according to the configuration provided
%       by infoOceanTabular.
%
%       The input file is read as a MATLAB table. Numeric variables
%       stored as text are converted to numeric arrays when possible.
%       Time coordinates can be read from an existing date column or
%       constructed from separate year, month, and day columns.
%
%       Only the coordinates and environmental variables selected in
%       the configuration are retained in the output.
%
%   Input
%       cfg - Configuration structure returned by infoOceanTabular.
%           filename       File to read.
%           coords         Names of the coordinate variables.
%           coordsbase     Original column names associated with each
%                          coordinate.
%           varnames       Names of the environmental variables.
%           index          Indices of the variables to read.
%           buildDateIndex Column indices used to construct timevec.
%           pivotYear      Threshold used to interpret two-digit years.
%
%   Output
%       out - Structure containing the imported dataset.
%           data       MATLAB table with the selected coordinates and
%                      environmental variables.
%           coords     Names of the coordinate variables.
%           varnames   Names of the selected environmental variables.
%           limits     Minimum and maximum values of the coordinates.
%           cfg        Configuration used to read the dataset.
%
%   Notes
%       When buildDateIndex is empty, the time coordinate is read from
%       the column identified in coordsbase.
%
%       When buildDateIndex contains two indices, they represent year
%       and month, and the first day of each month is assigned.
%       When it contains three indices, they represent year, month,
%       and day.
%
%       Two-digit years are interpreted using pivotYear:
%           00 to pivotYear-1  -> 2000 to 20xx
%           pivotYear to 99    -> 19xx
%
%   See also
%       infoOceanTabular, readOceanData, readtable
%
%   OceanDataTools
%   EGR 2026 + IA

if isfield(cfg,'table')
    T = cfg.table;
else
    T = readtable(cfg.filename,'NumHeaderLines',cfg.numHeaderLines);
end
for k = 1:width(T)
    name = T.Properties.VariableNames{k};
    x = T.(name);
    if iscellstr(x) || isstring(x)
        y = str2double(x);
        if ~all(isnan(y))
            T.(name) = y;
        end
    end
end

idx = strcmpi(cfg.coords,'timevec');
if any(idx)
    if isempty(cfg.buildDateIndex)
        name = cfg.coordsbase{idx};
        if ~isdatetime(T.(name))
            T.(name) = datetime(T.(name));
        end
    else
        dateIndex = cfg.buildDateIndex;
        dateData = zeros(height(T),3);
        dateData(:,1:2) = T{:,dateIndex(1:2)};
        if numel(dateIndex)==3
            dateData(:,3) = T{:,dateIndex(3)};
        else
            dateData(:,3) = 1;
        end
        years = dateData(:,1);
        id = years>=0 & years<100;
        years(id & years<cfg.pivotYear) = years(id & years<cfg.pivotYear) + 2000;
        years(id & years>=cfg.pivotYear) = years(id & years>=cfg.pivotYear) + 1900;
        dateData(:,1) = years;
        T.timevec = datetime(dateData);
        T(:,dateIndex) = [];
    end
end

coordNames = strings(1,numel(cfg.coords));
for k = 1:numel(cfg.coords)
    if strcmp(cfg.coords{k},'timevec') && ~isempty(cfg.buildDateIndex)
        coordNames(k) = "timevec";
    else
        coordNames(k) = string(cfg.coordsbase{k});
    end
end

varNames = cfg.varnames(cfg.index);
keepNames = [coordNames,varNames];
T = T(:,cellstr(keepNames));

limits = {'lat','lon','time','depth'};
out.limits = struct;
for k = 1:numel(cfg.coords)
    name = coordNames(k);
    x = T.(name);
    if isdatetime(x)
        out.limits.(limits{k}) = [min(x) max(x)];
    else
        out.limits.(limits{k}) = [min(x,[],'omitnan') max(x,[],'omitnan')];
    end
end

for k = 1:numel(cfg.coords)
    out.(cfg.coords{k}) = T.(coordNames(k));
end
for k = 1:numel(varNames)
    out.(varNames(k)) = T.(varNames(k));
end
end
