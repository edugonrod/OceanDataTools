function cfg = infoOceanTabular(file,varargin)
%infoOceanTabular Inspect a tabular oceanographic dataset.
%
%   CFG = infoOceanTabular(FILE) inspects a tabular dataset and
%   returns:
%
%       CFG   Configuration structure for READOCEANTABULAR.
%
%   INPUT
%
%   FILE
%       Name of the input tabular file.
%
%   Name-Value arguments
%
%   LonName
%       Name of the longitude column.
%
%   LatName
%       Name of the latitude column.
%
%   TimeName
%       Name of the time column.
%
%   DepthName
%       Name of the depth column.
%
%   BuildDateIndex
%       Column indices used to construct timevec.
%       Indices must be specified in the order [year, month, day].
%       If only two indices are provided, day is set to 1.
%
%   PivotYear
%       Two-digit year threshold used to interpret years.
%       Years below the threshold are assigned to the 2000s,
%       while years equal to or above it are assigned to the 1900s.
%       Default: 50.
%
%   OUTPUT
%
%       CFG
%           cfg.coords
%               Names used internally for detected coordinates:
%               'latvec', 'lonvec', 'timevec', 'depthvec'.
%
%           cfg.coordsbase
%               Original column names corresponding to cfg.coords.
%
%           cfg.varnames
%               Names of data variables, excluding coordinates.
%
%           cfg.info
%               Structure containing information about the file,
%               including coordinate limits and table dimensions.
%
%   SEE ALSO
%       READOCEANTABULAR
%
%   OceanDataTools
%   EGR 2026 + IA

opt.LonName = "";
opt.LatName = "";
opt.TimeName = "";
opt.DepthName = "";
opt.NumHeaderLines = 0;
opt.BuildDateIndex = [];
opt.PivotYear = 50;

for k = 1:2:numel(varargin)
    name = varargin{k};
    value = varargin{k+1};
    switch lower(name)
        case 'lonname'
            opt.LonName = value;
        case 'latname'
            opt.LatName = value;
        case 'timename'
            opt.TimeName = value;
        case 'depthname'
            opt.DepthName = value;
        case 'numheaderlines'
            opt.NumHeaderLines = value;
        case 'builddateindex'
            opt.BuildDateIndex = value;
        case 'pivotyear'
            opt.PivotYear = value;
        otherwise
            error('Unknown option "%s".',name)
    end
end

buildDateIndex = opt.BuildDateIndex;
pivotYear = opt.PivotYear;

if istable(file)
    T = file;
    header = strings(0,1);
    filename = "";
elseif ischar(file) || (isstring(file) && isscalar(file))
    if ~isfile(file)
        error('File "%s" does not exist.',file)
    end
    header = readlines(file);
    header = header(1:opt.NumHeaderLines);
    T = readtable(file,'NumHeaderLines',opt.NumHeaderLines);
    filename = string(file);
else
    error('Input must be a filename or a MATLAB table.')
end

names = string(T.Properties.VariableNames);
low = lower(names);

ilon = find(contains(low,"lon") | low == "x",1);
ilat = find(contains(low,"lat") | low == "y",1);
iz = find(contains(low,"depth") | contains(low,"prof") | low == "z",1);
itim = find(contains(low,"time") | contains(low,"date") | low == "fech",1);

indices = {ilon,ilat,iz,itim};
namesopt = ["LonName","LatName","DepthName","TimeName"];
labels = ["longitude","latitude","depth","time"];

for k = 1:numel(namesopt)
    name = opt.(namesopt(k));
    if name ~= ""
        idx = find(strcmpi(names,name),1);
        if isempty(idx)
            warning('infoOceanTabular:ColumnNotFound',...
                '%s column "%s" was not found. Using automatic detection.',...
                labels(k),name)
        else
            indices{k} = idx;
        end
    end
end
[ilon,ilat,iz,itim] = deal(indices{:});

if ~isempty(buildDateIndex)
    if numel(buildDateIndex)<2 || numel(buildDateIndex)>3 || ...
            any(buildDateIndex<1) || any(buildDateIndex>numel(names)) || ...
            any(buildDateIndex~=fix(buildDateIndex))
        error('BuildDateIndex must contain two or three valid column indices.')
    end
    if numel(unique(buildDateIndex))~=numel(buildDateIndex)
        error('BuildDateIndex must contain unique column indices.')
    end
    itim = [];
end

if ~isscalar(pivotYear) || ~isnumeric(pivotYear) || ...
        ~isfinite(pivotYear) || pivotYear<0 || pivotYear>99
    error('PivotYear must be a numeric scalar between 0 and 99.')
end

dateIndex = buildDateIndex;
coordindex = [ilat,ilon,itim,dateIndex,iz];
coordindex = coordindex(coordindex>0);

coords = {};
coordsbase = {};

if ~isempty(ilat)
    coords{end+1} = 'latvec';
    coordsbase{end+1} = char(names(ilat));
end
if ~isempty(ilon)
    coords{end+1} = 'lonvec';
    coordsbase{end+1} = char(names(ilon));
end
if ~isempty(itim) || ~isempty(dateIndex)
    coords{end+1} = 'timevec';
    if ~isempty(dateIndex)
        coordsbase{end+1} = cellstr(names(dateIndex));
    else
        coordsbase{end+1} = char(names(itim));
    end
end
if ~isempty(iz)
    coords{end+1} = 'depthvec';
    coordsbase{end+1} = char(names(iz));
end

colindex = setdiff(1:numel(names),coordindex,'stable');
varnames = names(colindex);

limits = {'lat','lon','time','depth'};
info.limits = struct;

for k = 1:numel(coords)
    if strcmp(coords{k},'timevec') && ~isempty(dateIndex)
        dateData = zeros(height(T),3);
        dateData(:,1:2) = [T{:,dateIndex(1)},T{:,dateIndex(2)}];
        if numel(dateIndex)==3
            dateData(:,3) = T{:,dateIndex(3)};
        else
            dateData(:,3) = 1;
        end
        years = dateData(:,1);
        idx = years>=0 & years<100;
        years(idx & years<pivotYear) = years(idx & years<pivotYear) + 2000;
        years(idx & years>=pivotYear) = years(idx & years>=pivotYear) + 1900;
        dateData(:,1) = years;
        x = datetime(dateData);
    else
        name = coordsbase{k};
        x = T.(name);
    end
    if isdatetime(x)
        info.limits.(limits{k}) = [min(x),max(x)];
    else
        info.limits.(limits{k}) = [min(x,[],'omitnan'),max(x,[],'omitnan')];
    end
end

info.filename = filename;
info.coords = coords;
info.varnames = varnames;
info.nrows = height(T);
info.ncols = numel(names);
info.header = header;

cfg.filename = info.filename;
cfg.coords = info.coords;
cfg.coordsbase = coordsbase;
cfg.varnames = info.varnames;
cfg.index = 1:numel(cfg.varnames);
cfg.numHeaderLines = opt.NumHeaderLines;
cfg.buildDateIndex = buildDateIndex;
cfg.pivotYear = pivotYear;
cfg.info = info;
cfg.filetype = "tabular";

if istable(file)
    cfg.table = T;
end
