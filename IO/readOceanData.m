function od = readOceanData(cfg, lats, lons, depths, options)
% Syntax
%   od = readOceanData(cfg)
%   od = readOceanData(cfg,lats,lons)
%   od = readOceanData(cfg,'unpack')
%   od = readOceanData(cfg,'unpack',true)
%   od = readOceanData(cfg,lats,lons,'unpack')
%
% Description
%   Reads an oceanographic dataset described by the configuration
%   structure CFG and returns an oceanData object. The function
%   automatically selects the appropriate reader according to the
%   dataset type.
%
% Input
%   cfg : struct
%       Configuration structure returned by INFOOCEANDATA.
%
%   lats : 1x2 numeric vector, optional
%       Latitude limits [min max]. Empty [] reads the full
%       latitude range.
%
%   lons : 1x2 numeric vector, optional
%       Longitude limits [min max]. Empty [] reads the full
%       longitude range.
%
%   'unpack'
%       Optional flag to unpack output variables into the MATLAB
%       base workspace using UNWRAPVARS.
%
% Output
%   od : oceanData
%       OceanData object containing the selected variables and
%       coordinates.
%
% Note
%
%   For datasets without an explicit time variable, temporal information
%   may be obtained from the dataset metadata and returned as timevec.
%
% Examples
%   cfg = infoOceanData("thetao.nc");
%   cfg.index = 1;
%   od = readOceanData(cfg);
%
%   od = readOceanData(cfg,[23 27],[-112 -108]);
% See also: infoOcean, readOceanNC, readOceanTabular, oceanData
%
% EGR 2026, with AI assistance.

arguments
    cfg
    lats = []
    lons = []
    depths = []
    options.Mode (1,1) string {mustBeMember(options.Mode, ["grid", "points"])} = "grid"
    options.BuildDateIndex = []
    options.RemoveHours (1,1) logical = true
    options.PivotYear = 50
    options.Unpack (1,1) logical = false
    options.Overwrite (1,1) logical = false
end

if ~isstruct(cfg)
    cfg = infoOcean(cfg);
end

switch lower(cfg.filetype)
    case "netcdf"
        if options.Mode == "points"
            S = readOceanNC(cfg,lats,lons,depths,Mode="points",RemoveHours=options.RemoveHours);
        elseif options.Mode == "grid"
            if isempty(lats) || isempty(lons)
                if isempty(depths)
                    S = readOceanNC(cfg,[],[],[],Mode="grid",RemoveHours=options.RemoveHours);
                else
                    S = readOceanNC(cfg,[],[],depths,Mode="grid",RemoveHours=options.RemoveHours);
                end
            else
                S = readOceanNC(cfg,lats,lons,depths,Mode="grid",RemoveHours=options.RemoveHours);
            end
        end
        cfg.filetype = options.Mode;
    case "tabular"
        S = readOceanTabular(cfg);
    otherwise
        error("Unsupported dataset type.")
end

cfg.limits = S.limits;
if isfield(S,'varcoords')
    cfg.varcoords = S.varcoords;
end
index = cfg.index;
cfg.varnames = cfg.varnames(index);
if isfield(cfg,'units')
    cfg.units = cfg.units(index);
end
cfg.index = 1:numel(cfg.varnames);
od = oceanData(S,cfg);
if options.Unpack
    f = properties(od);
    for k = 1:numel(f)
        if options.Overwrite || ~evalin('base',sprintf('exist(''%s'',''var'')',f{k}))
            assignin('base',f{k},od.(f{k}));
        end
    end
end
