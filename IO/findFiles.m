function files = findFiles(rootPath, outputType)
%FINDFILES Recursively search files and return full paths.
%
%   files = findFiles()
%   files = findFiles('*.m')
%   files = findFiles('/path/data/*.nc')
%   files = findFiles('*.nc', 'struct')
%
% Performs a recursive file search starting from a specified
% directory and returns matching file paths.
%
% By default, output is returned as a string column vector.
% A structure output similar to DIR can optionally
% be requested.
%
% INPUT
%
%   rootPath
%       Search path and optional filename pattern.
%
%       Examples:
%
%           findFiles()
%               Search all files from current folder.
%
%           findFiles('*.m')
%               Search MATLAB files recursively.
%
%           findFiles('/data/*.nc')
%               Search NetCDF files in /data.
%
%   outputType
%       Output format:
%
%           'list'
%               String column vector (default).
%
%           'struct'
%               Structure output similar to DIR.
%
% OUTPUT
%
%   files
%       By default:
%
%           String column vector containing full paths
%           to matching files.
%
%       Example:
%
%           "/path/file1.nc"
%           "/path/file2.nc"
%
%       If outputType = 'struct':
%
%           Structure array with fields:
%
%               .name
%                   Full path to the file or directory.
%
%               .date
%                   File modification date.
%
%               .bytes
%                   File size in bytes.
%
%               .isdir
%                   Logical flag indicating whether the
%                   entry is a directory.
%
% DESCRIPTION
%
%   The function performs a recursive directory search
%   using DIR and the '**' wildcard.
%
%   By default, full file paths are returned as a
%   string column vector for convenient downstream use.
%
%   When requested, a structure similar to DIR is
%   returned, replacing the NAME field with full
%   file paths.
%
%   The entries '.' and '..' are automatically removed
%   from the output.
%
% EXAMPLES
%
%   files = findFiles('*.m');
%
%   files = findFiles('/data/*.nc');
%
%   out = readOceanNC(findFiles('*.nc'));
%
%   S = findFiles('*.nc', 'struct');
%
% SEE ALSO
%
%   DIR, FULLFILE
%
% EGR 2016 + IA

arguments
    rootPath {mustBeText} = pwd
    outputType {mustBeMember(outputType, ["list","struct"])} = "list"
end

rootPath = string(rootPath);

% Separar ruta y patrón
if ~contains(rootPath, filesep) && contains(rootPath, ['*', '?'])
    basePath = string(pwd);
    pattern = rootPath;
else
    [folder, name, ext] = fileparts(rootPath);
    basePath = folder;
    if basePath == ""
        basePath = pwd;
    end
    pattern = name + ext;
    if pattern == ""
        pattern = "*";
    end
end

% Búsqueda recursiva
allFiles = dir(fullfile(basePath, "**", pattern));

% Construir struct con ruta completa en .name
if ~isempty(allFiles)
    % Pre-asignar struct
    files = struct('name', {}, 'date', {}, 'bytes', {}, 'isdir', {});
    files = repmat(files, size(allFiles));
    for i = 1:numel(allFiles)
        files(i).name = char(fullfile(allFiles(i).folder, allFiles(i).name));
        files(i).date = allFiles(i).date;
        files(i).bytes = allFiles(i).bytes;
        files(i).isdir = allFiles(i).isdir;
    end

    % Filtrar . y ..
    names = {files.name};
    [~, fname] = cellfun(@fileparts, names, 'UniformOutput', false);
    isDotDir = false(size(files));
    for i = 1:numel(files)
        if files(i).isdir && (strcmp(fname{i}, '.') || strcmp(fname{i}, '..'))
            isDotDir(i) = true;
        end
    end
    files(isDotDir) = [];
    if outputType == "list"
    files = string({files.name})';
    end
else
    if outputType == "list"
        files = strings(0,1);
    else
        files = struct('name', {}, 'date', {}, 'bytes', {}, 'isdir', {});
    end
end
