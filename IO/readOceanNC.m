function datanc = readOceanNC(cfg, lats, lons, depths, options)
%readOceanNC Read and subset oceanographic NetCDF datasets
%
%   out = readOceanNC(cfg,lats,lons)
%   out = readOceanNC(cfg,lats,lons,depths)
%   out = readOceanNC(...,Mode="points")
%   out = readOceanNC(...,RemoveHours=true)
%
%   Reads variables from one or more NetCDF files and extracts a spatial
%   subset defined by latitude, longitude and optional depth limits.
%   Variables are automatically reordered to LAT × LON × TIME × DEPTH.
%   When multiple files are provided, their data are concatenated along
%   the time dimension, or along the last dimension when no time variable
%   is available.
%
%   INPUTS
%
%   cfg       Configuration structure returned by INFOOCEAN. This
%             structure contains the file names, variable names and
%             coordinate names detected in the dataset.
%
%   lats      Two-element vector specifying latitude limits:
%                 [latmin latmax]
%             If empty, the full latitude range is used.
%
%   lons      Two-element vector specifying longitude limits:
%                 [lonmin lonmax]
%             If empty, the full longitude range is used.
%
%   depths Two-element vector specifying depth limits:
%                 [depthmin depthmax]
%             The nearest available depth levels are selected.
%             If empty or omitted, all depth levels are read.
%
%   NAME-VALUE OPTIONS
%
%   Mode      Reading mode:
%                 "grid"   Extracts a rectangular grid subset (default).
%                 "points" Extracts values at individual geographic
%                          locations defined by paired latitude and
%                          longitude coordinates.
%
%   RemoveHours
%             Logical value indicating whether time values should be
%             shifted to the beginning of their respective days.
%             Default: false.
%
%   LONGITUDE REFERENCE SYSTEM
%   The behaviour of longitude subsetting depends on cfg.lonref, which is
%   automatically defined by INFOOCEAN and can be modified manually if
%   needed.
%
%   Possible values:
%       'greenwich'
%           Dataset uses longitudes in the range −180 to 180.
%           Longitude limits must be provided in the same system.
%       'equivalent360'
%           Dataset uses longitudes in the range 0 to 360 but equivalent to
%           a −180 to 180 representation. Longitude limits given in either
%           system are accepted and internally adjusted.
%       'native360'
%           Dataset uses a 0 to 360 convention that should not be wrapped to
%           −180 to 180 (e.g. ERSST). Longitude limits given in −180 to 180
%           are internally converted only for indexing, while output
%           coordinates remain unchanged.
%
%   If longitude subsetting returns incorrect regions when using
%   'equivalent360', set:
%
%       cfg.lonref = 'native360';
%
%   before calling READOCEANNC.
%
%   OUTPUT
%   out       Structure containing the extracted data and metadata.
%
%             Coordinates
%               out.latvec
%               out.lonvec
%               out.timevec
%               out.depthvec
%
%             Metadata
%               out.varnames
%               out.varcoords
%               out.units
%               out.longname
%               out.coords
%               out.limits
%
%             File information
%               out.nt_per_file   Number of time steps per file
%               out.nfiles        Number of input files
%
%             Optional palette
%               out.palette
%
%             Data variables
%               out.<varname>
%
%   DIMENSIONS OF OUTPUT VARIABLES
%
%   In "grid" mode, variables are returned with dimensions ordered as:
%       LAT × LON × TIME × DEPTH
%
%   Depending on the available dimensions, variables may have fewer
%   dimensions:
%       lat × lon
%       lat × lon × time
%       lat × lon × depth
%       lat × lon × time × depth
%
%   In "points" mode, the first dimension represents the requested
%   geographic locations. The remaining dimensions represent time
%   and depth, when available.
%
%   TIME HANDLING
%
%   If the dataset contains a time variable, its units attribute
%   (e.g. "days since YYYY-MM-DD") is used to construct the time vector.
%   Time units and reference dates are read independently for each file.
%
%   If no time variable exists, the function attempts to read the
%   attribute "time_coverage_start" from each file. This is common
%   in satellite datasets such as OceanColor.
%
%   out.timevec is returned as a column vector.
%   out.nt_per_file indicates the number of time steps read from each file.
%
%   MISSING VALUES
%   Values defined by the attributes
%       _FillValue
%       missing_value
%   are converted to NaN.
%
%   SCALE FACTOR AND OFFSET
%   Attributes "scale_factor" and "add_offset" are ignored because
%   most modern oceanographic datasets already store physical values.
%
%   DATASETS SUPPORTED
%   The function has been tested with datasets such as:
%       OceanColor
%       CMEMS / Copernicus Marine
%       CCMP winds
%       Satellite altimetry products
%       Gridded ocean model outputs
%       GHRSST-MUR data
%
%   UNPACKING
%   The output structure can be unpacked into the caller workspace using
%   UNWRAPVARS:
%
%       out = readOceanNC(cfg,lats,lons);
%       unwrapVars(out);
%
%   To replace existing variables:
%
%       unwrapVars(out,true);
%
%   EXAMPLE 1: Single file
%       cfg = infoOcean('adt.nc');
%       lons = [-130 -110];
%       lats = [20 35];
%       out = readOceanNC(cfg,lats,lons);
%       imagesc(out.lonvec,out.latvec,out.adt)
%       axis xy
%
%   EXAMPLE 2: Multiple files
%       files = {'adt_20200101.nc'
%           'adt_20200102.nc'
%           'adt_20200103.nc'};
%       cfg = infoOcean(files);
%       out = readOceanNC(cfg,[20, 35],[-130, -110]);
%       size(out.adt)
%
%   EXAMPLE 3: Depth selection
%       cfg = infoOcean('temperature.nc');
%       out = readOceanNC(cfg,[20, 35],[-130, -110],[0, 200]);
%       size(out.temperature)
%
%   EXAMPLE 4: Point extraction
%       cfg = infoOcean('temperature.nc');
%       lats = [24.5, 25.0, 26.0];
%       lons = [-110.5, -111.0, -112.0];
%       out = readOceanNC(cfg,lats,lons,Mode="points");
%       size(out.temperature)
%
%   SEE ALSO
%       INFOOCEAN, NCREAD, NCINFO, UNWRAPVARS
%
%   Author: EGR 2016 + IA help


arguments
    cfg
    lats = []
    lons = []
    depths = []
    options.Mode (1,1) string {mustBeMember(options.Mode, ["grid", "points"])} = "grid"
    options.RemoveHours (1,1) logical = true
end

if ~isstruct(cfg)
    cfg = infoOcean(cfg);
end
ncfiles = cfg.filename;
if ischar(ncfiles) || isstring(ncfiles)
    ncfiles = cellstr(ncfiles);
end
nfiles = numel(ncfiles);
file0 = ncfiles{1};
info0 = ncinfo(file0);
timeInfo = cfg.info.time;
allvars = {info0.Variables.Name};
if any(cfg.index < 1 | cfg.index > numel(cfg.varnames))
    error("readOceanNC:InvalidIndex","cfg.index contains indices outside the available variables.")
end

if options.Mode == "points"
    if ~isnumeric(lats) || ~isnumeric(lons) || ~isreal(lats) || ~isreal(lons) || ...
            ~isvector(lats) || ~isvector(lons) || isempty(lats) || isempty(lons) || ...
            numel(lats) ~= numel(lons) || any(~isfinite(lats)) || any(~isfinite(lons))
        error("readOceanNC:InvalidPoints","Latitude and longitude must be finite numeric vectors with the same nonzero number of elements.")
    end
    lats = lats(:);
    lons = lons(:);
end

Lat = ncread(file0,cfg.coordsbase{strcmp(cfg.coords,'latvec')});
Lon = ncread(file0,cfg.coordsbase{strcmp(cfg.coords,'lonvec')});
lonName = cfg.coordsbase{strcmp(cfg.coords,'lonvec')};
latName = cfg.coordsbase{strcmp(cfg.coords,'latvec')};
lonDims = {info0.Variables(strcmp(allvars,lonName)).Dimensions.Name};
latDims = {info0.Variables(strcmp(allvars,latName)).Dimensions.Name};
if nargin < 2 || isempty(lats)
    lats = [min(Lat(:)) max(Lat(:))];
end

if nargin < 3 || isempty(lons)
    lons = [min(Lon(:)) max(Lon(:))];
end

if isfield(cfg,'lonref')
    switch lower(cfg.lonref)
        case 'equivalent360'
            w360 = true;
        case {'greenwich','native360'}
            w360 = false;
        otherwise
            w360 = min(Lon(:)) >= 0;
    end
else
    try
        lonmin = ncreadatt(file0,cfg.lonname,'valid_min');
        w360 = lonmin >= 0;
    catch
        w360 = min(Lon(:)) >= 0;
    end
end

if options.Mode == "grid"
    if w360
        if abs(diff(lons)) < 360
            lons = mod(lons,360);
        else
            lons = [min(Lon(:)) max(Lon(:))];
        end
    elseif isfield(cfg,'lonref') && strcmpi(cfg.lonref,'native360')
        if abs(diff(lons)) < 360
            lons = mod(lons,360);
        else
            lons = [min(Lon(:)) max(Lon(:))];
        end
    else
        if abs(diff(lons)) >= 360
            lons = [min(Lon(:)) max(Lon(:))];
        end
    end
    ixlon = sort(dsearchn(Lon(:), lons(:)));
    ixlat = sort(dsearchn(Lat(:), lats(:)));
    lonvec = double(Lon(ixlon(1):ixlon(2)));
    latvec = double(Lat(ixlat(1):ixlat(2)));
    Nx = numel(lonvec);
    Ny = numel(latvec);
elseif options.Mode == "points"
    if w360 || (isfield(cfg,'lonref') && strcmpi(cfg.lonref,'native360'))
        lons = mod(lons,360);
    end
    ixlon = dsearchn(Lon(:), lons(:));
    ixlat = dsearchn(Lat(:), lats(:));
    lonvec = double(Lon(ixlon));
    latvec = double(Lat(ixlat));
    Nx = numel(lonvec);
    Ny = 1;
end

if w360 && options.Mode == "grid"
    lonvec = wrapTo180(lonvec);
end
datanc.lonvec = lonvec;
datanc.latvec = latvec;

if any(strcmp(cfg.coords,'depthvec'))
    z = ncread(file0,cfg.coordsbase{strcmp(cfg.coords,'depthvec')});
    if isempty(depths)
        ixdepth = [1, numel(z)];
    else
        if ~isnumeric(depths) || ~isreal(depths) || numel(depths) ~= 2 || any(~isfinite(depths))
            error("readOceanNC:InvalidDepthLimits","Depth limits must be a finite numeric two-element vector.")
        end
        ixdepth = sort(dsearchn(double(z(:)),depths(:)));
    end
    datanc.depthvec = double(z(ixdepth(1):ixdepth(2)));
    Nz = numel(datanc.depthvec);
elseif ~isempty(depths)
    error("readOceanNC:NoDepth","Depth limits cannot be specified because the dataset has no depth coordinate.")
end

nvars = numel(cfg.index);
datanc.varnames = cfg.varnames(cfg.index);
datanc.timevec = datetime.empty(0,1);
datanc.coords = {'latvec', 'lonvec'};
if any(strcmp(cfg.coords,'depthvec'))
    datanc.coords{end+1} = 'depthvec';
end
if ~strcmp(timeInfo.source,'none')
    datanc.coords{end+1} = 'timevec';
end
datanc.nt_per_file = [];
datanc.nfiles = nfiles;
flipLat = false;
flipLon = false;
if options.Mode == "grid"
    flipLat = datanc.latvec(1) > datanc.latvec(end);
    flipLon = datanc.lonvec(1) > datanc.lonvec(end);
    if flipLat
        datanc.latvec = flip(datanc.latvec);
    end
    if flipLon
        datanc.lonvec = flip(datanc.lonvec);
    end
end

for k = 1:nfiles
    if strcmp(timeInfo.source,'variable')
        tunits = ncreadatt(ncfiles{k},timeInfo.name,'units');
        parts = regexp(tunits,'(\w+)\s+since\s+([0-9\-:\s]+)','tokens','once');
        tunit = lower(parts{1});
        tref = strtrim(parts{2});
        if contains(tref,':')
            t0 = datetime(tref,'InputFormat','yyyy-MM-dd HH:mm:ss');
        else
            t0 = datetime(tref,'InputFormat','yyyy-MM-dd');
        end
        t = double(ncread(ncfiles{k},timeInfo.name));
        nt = numel(t);
        datanc.nt_per_file(k) = nt;
        if contains(tunit,'second')
            time = t0 + seconds(t(:));
        elseif contains(tunit,'hour')
            time = t0 + hours(t(:));
        elseif contains(tunit,'day')
            time = t0 + days(t(:));
        elseif contains(tunit,'month')
            if all(abs(t(:)-round(t(:))) < 1e-6)
                time = t0 + calmonths(round(t(:)));
            else
                time = t0 + days(30.4375*t(:));
            end
        end
    elseif strcmp(timeInfo.source,'attribute')
        nt = 1;
        datanc.nt_per_file(k) = nt;
        info = ncinfo(ncfiles{k});
        names = string({info.Attributes.Name});
        itime = contains(lower(names),"time");
        dates = datetime.empty(0,1);
        for i = find(itime)
            t = ncreadatt(ncfiles{k},'/',names(i));
            try
                dates(end+1) = datetime(t(1:19),'InputFormat','yyyy-MM-dd''T''HH:mm:ss');
            catch
            end
        end
        if isscalar(dates)
            time = dates;
        elseif numel(dates) == 2
            time = dates(1) + (dates(2)-dates(1))/2;
        else
            time = NaT;
        end
    end
    if options.RemoveHours
        time = dateshift(time,"start","day");
    end
    datanc.timevec = [datanc.timevec; time(:)];
end

flipDepth = isfield(datanc,'depthvec') && datanc.depthvec(1) > datanc.depthvec(end);
for v = 1:nvars
    varname = cfg.varnames{cfg.index(v)};
    iv = find(strcmp(allvars,varname));
    vinfo = info0.Variables(iv);
    dims = arrayfun(@(x) x.Name, vinfo.Dimensions, 'UniformOutput', false);
    nd = numel(dims);
    start = ones(1,nd);
    count = vinfo.Size;
    ilon = find(ismember(dims,lonDims));
    ilat = find(ismember(dims,latDims));
    if options.Mode == "grid"
        start(ilon) = ixlon(1);
        count(ilon) = Nx;
        start(ilat) = ixlat(1);
        count(ilat) = Ny;
    elseif options.Mode == "points"
        count(ilon) = 1;
        count(ilat) = 1;
    end
    itim = [];
    iz = [];
    if strcmp(timeInfo.source,'variable')
        itim = find(strcmp(dims,timeInfo.name));
    end
    if any(strcmp(cfg.coords,'depthvec'))
        iz = find(strcmp(dims,cfg.coordsbase{strcmp(cfg.coords,'depthvec')}));
        if ~isempty(iz)
            start(iz) = ixdepth(1);
            count(iz) = Nz;
        end
    end

    perm = [ilat, ilon, itim, iz];
    units = getattr(file0,varname,'units','');
    if ~isempty(units)
        datanc.units.(varname) = units;
    end
    lname = getattr(file0,varname,'long_name','');
    if ~isempty(lname)
        datanc.longname.(varname) = lname;
    end
    fillv = getattr(file0,varname,'_FillValue',[]);
    missv = getattr(file0,varname,'missing_value',[]);
    isKelvin = false;
    if ~isempty(units)
        u = lower(units);
        if contains(u,'kelvin') || strcmp(u,'k')
            isKelvin = true;
            datanc.units.(varname) = 'Celsius';
        end
    end

    sz = vinfo.Size;
    if options.Mode == "grid"
        sz(ilon) = Nx;
        sz(ilat) = Ny;
        sz(ilat) = Ny;
        if ~isempty(iz)
            sz(iz) = Nz;
        end
        if isempty(itim)
            dat = nan([sz, nfiles]);
        else
            sz(itim) = sum(datanc.nt_per_file);
            dat = nan(sz);
        end
    elseif options.Mode == "points"
        sz(ilon) = 1;
        sz(ilat) = 1;
        sz = sz(perm);
        sz([1, 2]) = [];
        if isempty(itim)
            if isempty(iz)
                dat = nan(Nx,nfiles);
            else
                dat = nan(Nx,sz(1),nfiles);
            end
        elseif isempty(iz)
            dat = nan(Nx,sum(datanc.nt_per_file));
        else
            dat = nan(Nx,sz(2),sum(datanc.nt_per_file));
        end
    end

    for k = 1:nfiles
        if options.Mode == "grid"
            raw = double(ncread(ncfiles{k},varname,start,count));
            raw = reshape(raw,count);
            bad = [fillv(:); missv(:)];
            if ~isempty(bad)
                raw(ismember(raw,bad)) = NaN;
            end
            if isKelvin
                raw = raw-273.15;
            end
            if isempty(itim)
                idx = repmat({':'},1,nd+1);
                idx{end} = k;
            else
                timeStart = sum(datanc.nt_per_file(1:k-1));
                idx = repmat({':'},1,nd);
                idx{itim} = timeStart+(1:datanc.nt_per_file(k));
            end
            dat(idx{:}) = raw;
        elseif options.Mode == "points"
            ncid = netcdf.open(ncfiles{k},'NOWRITE');
            varid = netcdf.inqVarID(ncid,varname);
            timeStart = sum(datanc.nt_per_file(1:k-1));
            for p = 1:Nx
                startPoint = start-1;
                startPoint(ilon) = ixlon(p)-1;
                startPoint(ilat) = ixlat(p)-1;
                raw = double(netcdf.getVar(ncid,varid,startPoint,count));
                bad = [fillv(:);missv(:)];
                if ~isempty(bad)
                    raw(ismember(raw,bad)) = NaN;
                end
                if isKelvin
                    raw = raw-273.15;
                end
                raw = permute(raw,perm);
                if isempty(itim)
                    if isempty(iz)
                        dat(p,k) = raw;
                    else
                        raw = reshape(raw,1,sz(1));
                        dat(p,:,k) = raw;
                    end
                elseif isempty(iz)
                    raw = reshape(raw,1,datanc.nt_per_file(k));
                    dat(p,timeStart+(1:datanc.nt_per_file(k))) = raw;
                else
                    raw = reshape(raw,datanc.nt_per_file(k),sz(2));
                    dat(p,:,timeStart+(1:datanc.nt_per_file(k))) = raw.';
                end
            end
            netcdf.close(ncid);
        end
    end

    % permute
    if options.Mode == "grid"
        sourceCoords = cfg.varcoords.(varname);
        if isempty(itim) && nfiles > 1
            sourceCoords{end+1} = 'timevec';
        end
        targetCoords = {'latvec', 'lonvec', 'timevec', 'depthvec'};
        targetCoords = targetCoords(ismember(targetCoords,sourceCoords));
        [~,perm] = ismember(targetCoords,sourceCoords);
        dat = permute(dat,perm);
    end

    if flipLat
        dat = flip(dat,1);
    end
    if flipLon
        dat = flip(dat,2);
    end
    if ~isempty(iz) && flipDepth
        if options.Mode == "grid"
            depthDim = find(perm == iz);
            dat = flip(dat,depthDim);
        elseif options.Mode == "points"
            dat = flip(dat,2);
        end
    end
    if options.Mode == "grid"
        varcoords = targetCoords;
        sz = size(dat);
        sz(end+1:numel(varcoords)) = 1;
        singleton = sz == 1;
        dat = squeeze(dat);
        varcoords(singleton) = [];
        datanc.varcoords.(varname) = varcoords;
    end
    datanc.(varname) = dat;
end

if flipDepth
    datanc.depthvec = flip(datanc.depthvec);
end

vars = {info0.Variables.Name};
ipal = find(strcmpi(vars,'palette'),1);

if ~isempty(ipal)
    datanc.palette = ncread(file0,'palette');
end

if options.Mode == "grid" && isfield(cfg.info,'mask')
    mask = ncread(file0,cfg.info.mask.name,start,count);
    mask = permute(mask,[2, 1]);
    if flipLat
        mask = flip(mask,1);
    end
    if flipLon
        mask = flip(mask,2);
    end
    datanc.mask = mask;
end
datanc.limits.lat = [min(datanc.latvec), max(datanc.latvec)];
datanc.limits.lon = [min(datanc.lonvec), max(datanc.lonvec)];
if isfield(datanc,'depthvec')
    datanc.limits.depth = [min(datanc.depthvec), max(datanc.depthvec)];
end
if ~isempty(datanc.timevec)
    datanc.limits.time = [min(datanc.timevec), max(datanc.timevec)];
end


end

function val = getattr(file,var,att,default)
try
    val = ncreadatt(file,var,att);
catch
    val = default;
end

end
