function writeNC(obj,filename,varname)
%WRITENC Export oceanData variables to a NetCDF file.

if isempty(varname)
    varname = string(obj.varnames);
end

% Select coordinates
nd = max(arrayfun(@(v) ndims(obj.(v)),varname));
coords = obj.coords(1:nd);
coordNames = string(coords);

% Remove existing file
if isfile(filename)
    delete(filename)
end

% Write coordinates
for k = 1:numel(coords)
    coordName = erase(coordNames(k),"vec");
    coordData = obj.(coords{k});
    dimName = char(coordName);
    if isdatetime(coordData)
        coordData = dateToYMD(coordData);
        dataType = "int32";
    else
        dataType = class(coordData);
    end
    nccreate(filename,dimName, "Dimensions",{dimName,numel(coordData)}, "Datatype",dataType);
    ncwrite(filename,dimName,coordData);
end

% Write variables
for k = 1:numel(varname)
    name = varname(k);
    data = obj.(name);

    % Variable dimensions
    nd = ndims(data);
    dims = cell(1,2*nd);
    for j = 1:nd
        coordName = erase(coordNames(j),"vec");
        dims{2*j-1} = char(coordName);
        dims{2*j} = size(data,j);
    end
    nccreate(filename,char(name), "Dimensions",dims, "Datatype",class(data));
    ncwrite(filename,char(name),data);

    % Variable units
    idx = find(strcmp(obj.cfg.varnames,char(name)),1);
    if ~isempty(idx) && ~isempty(obj.cfg.units{idx})
        ncwriteatt(filename,char(name),"units",obj.cfg.units{idx});
    end

end

% Global spatial and temporal limits
limits = obj.cfg.limits;
ncwriteatt(filename,"/","geospatial_lat_min",limits.lat(1));
ncwriteatt(filename,"/","geospatial_lat_max",limits.lat(2));
ncwriteatt(filename,"/","geospatial_lon_min",limits.lon(1));
ncwriteatt(filename,"/","geospatial_lon_max",limits.lon(2));

end
