function cfg = infoOcean(file, varargin)
%INFOOCEAN Inspect an oceanographic dataset.
%
% CFG = INFOOCEAN(FILE) inspects an oceanographic dataset and returns a
% configuration structure describing its contents. The function
% automatically detects the file format and calls the appropriate reader.
%
% The returned configuration can be modified before reading the data with
% READOCEANDATA.
%
% Input
% -----
% file : string or char
%     Input dataset filename.
%
% Output
% ------
% cfg : struct
%     Dataset configuration structure.
%
% Example
% -------
% cfg = infoOcean("thetao.nc");
% cfg.index = 1;
% od = readOceanData(cfg);
%
% See also: readOceanData, infoOceanNC, infoOceanTabular
%
% EGR 2026, with AI assistance.

if istable(file)
    cfg = infoOceanTabular(file,varargin{:});
elseif ischar(file) || iscell(file) || isstring(file)
    firstFile = string(file);
    firstFile = firstFile(1);
    [~,~,ext] = fileparts(firstFile);
    switch lower(ext)
        case ".nc"
            cfg = infoOceanNc(file);
        otherwise
            cfg = infoOceanTabular(file,varargin{:});
    end
else
    error("infoOcean:InvalidInput", ...
        "Input must be a filename, a file list, or a MATLAB table.");
end
