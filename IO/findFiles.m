function files = findFiles(rootPath, options)
%FINDFILES Search for files and return full paths.
%
%   files = findFiles(rootPath, Name=Value)
%
%   Searches for files matching the specified path and
%   filename pattern. The search is recursive by default.
%
% INPUT
%
%   rootPath
%       Search path and optional filename pattern.
%       Defaults to the current folder.
%
%   Options
%       outputType   'list' (default) or 'struct'.
%       recursive    Search subdirectories (default: true).
%
% OUTPUT
%
%   files
%       String column vector of full paths, or a structure
%       array similar to DIR when outputType is 'struct'.
%
% EXAMPLES
%
%   files = findFiles('*.m');
%   files = findFiles('/data/*.nc', recursive=false);
%   files = findFiles('*.nc', outputType='struct');
%
% SEE ALSO
%
%   DIR, FULLFILE
%
% EGR 2016 + IA

arguments
    rootPath {mustBeText} = pwd
    options.outputType {mustBeMember(options.outputType, ["list", "struct"])} = "list"
    options.recursive logical = true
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
if options.recursive
    allFiles = dir(fullfile(basePath, "**", pattern));
else
    allFiles = dir(fullfile(basePath, pattern));
end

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
    if options.outputType == "list"
        files = string({files.name})';
    end
else
    if options.outputType == "list"
        files = strings(0,1);
    else
        files = struct('name', {}, 'date', {}, 'bytes', {}, 'isdir', {});
    end
end
