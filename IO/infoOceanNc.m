function cfg = infoOceanNc(file)
%infoOceanNc Inspect oceanographic NetCDF file and propose read configuration
%
%   CFG = infoOceanNc(FILE) inspects an oceanographic NetCDF file
%   and identifies coordinate variables, data variables and basic
%   metadata. The function returns a configuration structure that can be
%   used directly by readOceanNC to read the dataset.
%
%   The function automatically detects longitude, latitude, time and
%   depth variables using common naming conventions used in oceanographic
%   datasets.
%
%   INPUT
%
%   FILE      Name of the NetCDF file to inspect. It can be provided as a
%             character array, string or cell array. If a cell array is
%             provided, only the first file is inspected, , but all files are
%             stored in cfg.filename for subsequent reading with readOceanNC.
%
%   OUTPUTS
%
%   CFG       Configuration structure used by readOceanNC.
%             Fields may include:
%               cfg.index
%               cfg.varnames
%               cfg.lonname
%               cfg.latname
%               cfg.zname
%               cfg.timename
%               cfg.filename
%               cfg.lonref
%                   Longitude reference convention used when subsetting data.
%                   Possible values:
%
%                       'greenwich'
%                       'equivalent360'
%                       'native360'
%
%                   Default value is inferred automatically by NCOCEANINFO.
%                   Change to 'native360' if longitude subsetting returns
%                   incorrect regions.
%
%               cfg.info
%
%             Structure containing file inspection information.
%             General information
%               info.filename
%             Coordinate names
%               info.coords.lon
%               info.coords.lat
%             Spatial limits
%               info.lonrange
%               info.latrange
%             Longitude reference system inferred from coordinate range:
%               'greenwich'      Longitudes defined in the range −180 to 180
%               'equivalent360'  Longitudes defined in the range 0 to 360 and
%                                equivalent to a −180 to 180 system
%
%             Note:
%               Some datasets use a 0 to 360 convention that is not directly
%               equivalent to −180 to 180 (e.g. ERSST). In those cases,
%               cfg.lonref should be manually set to:
%                   'native360'
%               before calling readOceanNC.
%             Optional depth information
%               info.depth.name
%               info.depth.range
%             Optional time information
%               info.time.name
%               info.time.units
%             Data variables
%               info.vars(k).name
%               info.vars(k).size
%               info.vars(k).units
%             Optional palette
%               info.palette
%
%   VARIABLE DETECTION
%   Longitude and latitude coordinates are detected automatically using
%   common variable names such as:
%       lon, longitude
%       lat, latitude
%   Time and depth variables are detected if variables named:
%       time
%       depth
%   are present in the dataset.
%
%   Data variables are identified as variables that contain both
%   longitude and latitude dimensions.
%
%   EXAMPLE
%       cfg = infoOceanNc('adt.nc');
%       cfg.varnames
%       info.lonrange
%       info.latrange
%
%   WORKFLOW EXAMPLE
%       cfg = infoOceanNc('adt.nc');
%       lonlims = [-130 -110];
%       latlims = [20 35];
%       out = infoOceanNc(cfg,lonlims,latlims);
%
%   SEE ALSO
%       readOceanNC
%       NCINFO
%       NCREAD
%
%   Author: EGR 2026 + IA

if isstring(file) || ischar(file)
    file = cellstr(file);
end

file0 = file;
if iscell(file)
    file = file{1};
end

nc = ncinfo(file);
names = {nc.Variables.Name};
low = lower(names);

ilon = find(strcmp(low,'lon') | strcmp(low,'longitude'),1);
if isempty(ilon)
    ilon = find(contains(low,'lon'),1);
end

ilat = find(strcmp(low,'lat') | strcmp(low,'latitude'),1);
if isempty(ilat)
    ilat = find(contains(low,'lat'),1);
end

lon = names{ilon};
lonvec = ncread(file,lon);
info.lonrange = [min(lonvec(:)) max(lonvec(:))];
if min(lonvec(:)) < 0
    info.lonref = 'greenwich';
else
    info.lonref = 'equivalent360';
end

lat = names{ilat};
latvec = ncread(file,lat);
info.latrange = [min(latvec(:)) max(latvec(:))];

info.filename = file;
info.coords.lon = lon;
info.coords.lat = lat;

itim = find(strcmp(low,'time'),1);
tim = [];
if ~isempty(itim)
    tim = names{itim};
    info.time.source = 'variable';
    info.time.name = tim;
    try
        info.time.units = ncreadatt(file,tim,'units');
    catch
        info.time.units = '';
    end
else
    attnames = {nc.Attributes.Name};
    ixtime = contains(lower(attnames),'time');
    timeNames = attnames(ixtime);
    timeDates = NaT(size(timeNames));
    for k = 1:numel(timeNames)
        value = ncreadatt(file,'/',timeNames{k});
        try
            value = string(value);
            timeDates(k) = datetime(extractBefore(value,17),'InputFormat',"yyyy-MM-dd'T'HH:mm");
        catch
            try
                timeDates(k) = datetime(extractBefore(value,11),'InputFormat',"yyyy-MM-dd");
            catch
            end
        end
    end
    valid = ~isnat(timeDates);
    if any(valid)
        timeDates = timeDates(valid);
        timeNames = timeNames(valid);
        [~,ix] = min(timeDates);
        info.time.source = 'attribute';
        info.time.name = timeNames{ix};
        info.time.units = 'datetime';
    end
end

iz = find(strcmp(low,'depth'),1);
zname = [];
if ~isempty(iz)
    zname = names{iz};
    zvec = ncread(file,zname);
    info.depth.name = zname;
    info.depth.range = [min(zvec(:)) max(zvec(:))];
end

exclude = {lon,lat};
if ~isempty(tim)
    exclude{end+1} = tim;
end

imask = find(strcmpi(names,'mask'),1);
maskname = [];
if ~isempty(imask)
    maskname = names{imask};
    exclude{end+1} = maskname;
end
if ~isempty(maskname)
    info.mask.name = maskname;
    info.mask.size = nc.Variables(imask).Size;
end

if ~isempty(zname)
    exclude{end+1} = zname;
end

datavars = names(~ismember(names,exclude));
ipal = find(strcmpi(datavars,'palette'),1);
if ~isempty(ipal)
    info.palette = datavars{ipal};
    datavars(ipal) = [];
end

lonDims = {nc.Variables(ilon).Dimensions.Name};
latDims = {nc.Variables(ilat).Dimensions.Name};
spatialDims = unique([lonDims,latDims],'stable');
keep = false(size(datavars));

for k = 1:numel(datavars)
    ix = find(strcmp(names,datavars{k}),1);
    if isempty(ix)
        continue
    end
    dims = nc.Variables(ix).Dimensions;
    if ~isstruct(dims) || isempty(dims)
        continue
    end
    dnames = {dims.Name};
    keep(k) = all(ismember(spatialDims,dnames));
end
datavars = datavars(keep);

% Variable information
cfg.varcoords = struct;
for k = 1:numel(datavars)
    v = datavars{k};
    ix = find(strcmp(names,v),1);
    vi = nc.Variables(ix);
    info.vars(k).name = v;
    info.vars(k).size = vi.Size;
    info.vars(k).dimensions = {vi.Dimensions.Name};
    att = {vi.Attributes.Name};
    iu = find(strcmp(att,'units'),1);
    if ~isempty(iu)
        info.vars(k).units = vi.Attributes(iu).Value;
    else
        info.vars(k).units = '';
    end

    % Variable coordinates
    dnames = info.vars(k).dimensions;
    varcoords = {};
    for j = 1:numel(dnames)
        if ismember(dnames{j},lonDims)
            varcoords{end+1} = 'lonvec';
        elseif ismember(dnames{j},latDims)
            varcoords{end+1} = 'latvec';
        elseif ~isempty(zname) && ismember(dnames{j},{nc.Variables(iz).Dimensions.Name})
            varcoords{end+1} = 'depthvec';
        elseif ~isempty(tim) && ismember(dnames{j},{nc.Variables(itim).Dimensions.Name})
            varcoords{end+1} = 'timevec';
        end
    end
    cfg.varcoords.(v) = varcoords;
end

cfg.index = 1:numel(datavars);
cfg.varnames = datavars';
cfg.units = {info.vars.units}';
cfg.filename = file0;

cfg.coordsbase = {lat;lon};
cfg.coords = {'latvec';'lonvec'};
if isfield(info,'time')
    cfg.coords{end+1} = 'timevec';
    if strcmp(info.time.source,'variable')
        cfg.coordsbase{end+1} = info.time.name;
    else
        cfg.coordsbase{end+1} = '';
    end
end
if ~isempty(zname)
    cfg.coords{end+1} = 'depthvec';
    cfg.coordsbase{end+1} = zname;
end

cfg.lonref = info.lonref;
cfg.filetype = "netcdf";
cfg.info = info;
