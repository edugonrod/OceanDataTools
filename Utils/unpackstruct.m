function unpackstruct(S,replace,exclude)
%UNPACKSTRUCT Copy struct fields to workspace
%
%   unpackstruct(S)
%   unpackstruct(S, replace)
%   unpackstruct(S, replace, exclude)
%
% Copies fields from a structure into the MATLAB
% base workspace as individual variables.
%
% INPUT
%
%   S
%       Structure to unpack.
%
%   replace
%       Logical flag indicating whether existing
%       variables should be overwritten.
%
%       Default:
%
%           false
%
%   exclude
%       Cell array containing field names to skip.
%
%       Default:
%
%           {}
%
% OUTPUT
%
%   Variables are created in the MATLAB base
%   workspace using structure field names.
%
% DESCRIPTION
%
%   The function copies structure fields as
%   individual variables to the MATLAB base
%   workspace.
%
%   Existing variables are preserved unless
%   replace = true.
%
%   Specific fields may be excluded using
%   the exclude input.
%
% EXAMPLES
%
%   unpackstruct(S)
%
%   unpackstruct(S, true)
%
%   unpackstruct(S, false, ...
%       {'units', 'longname', 'palette'})
%
%   out = readOceanNC(cfg);
%
%   unpackstruct(out)
%
% SEE ALSO
%
%   STRUCT
%   ASSIGNIN
%   READOCEANNC
%
% EGR 2016 + IA help

if nargin < 2 || isempty(replace)
    replace = false;
end

if nargin < 3
    exclude = {};
end

f = fieldnames(S);
for k = 1:numel(f)
    name = f{k};
    if any(strcmp(name,exclude))
        continue
    end

    if ~replace
        if evalin('caller',sprintf('exist(''%s'',''var'')',name))
            continue
        end
    end
    assignin('base', name, S.(name));
end
