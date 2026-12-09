function varargout = unwrapVars(X,names,replace)
%UNWRAPVARS Extract selected contents from a struct, object, or cell
%
%   unwrapVars(X)
%   unwrapVars(X,names)
%   unwrapVars(X,names,replace)
%
% Extracts selected fields or properties either as output variables or
% directly into the caller workspace.
%
% INPUT
%   X
%       Struct, object, or cell array.
%   names
%       Cell array or string array with the names to extract.
%       Default: all available names.
%   replace
%       Logical flag indicating whether existing variables should be
%       overwritten.
%       Default: false
%
% OUTPUT
%   Requested values are returned as output arguments when specified.
%   Otherwise, they are assigned to the caller workspace.
%
% EXAMPLES
%   unwrapVars(S)
%   unwrapVars(S,{'sst','chl'})
%   unwrapVars(S,{'sst','chl'},true)
%   [sst,chl] = unwrapVars(S,{'sst','chl'})
%
% SEE ALSO
%   ASSIGNIN
%
% EGR 2026 + IA help

if nargin<2 || isempty(names)
    names = {};
end
if nargin<3 || isempty(replace)
    replace = false;
end

if isstruct(X) || isobject(X)
    if isstruct(X)
        f = fieldnames(X);
        vals = struct2cell(X);
    else
        f = properties(X);
        vals = cell(size(f));
    end

    if isempty(names)
        if isobject(X) && isprop(X,'index') && isprop(X,'varnames')
            names = X.varnames(X.index);
        else
            names = f;
        end
    end

    workspaceVars = evalin('caller','who');
    [~,idx] = ismember(workspaceVars,names);
    notExtracted = workspaceVars(idx>0);

    if ~isempty(names)
        [~,idx] = ismember(names,f);
        missing = names(idx==0);
        if ~isempty(missing)
            warning('Variables not extracted: %s',strjoin(missing,', '))
        end
        keep = idx>0;
        text = evalc('disp(X)');
        clean = regexprep(text,'<[^>]*>','');
        tokens = regexp(clean,'^\s*([a-zA-Z0-9_]+)\s*:', 'tokens','lineanchors');
        f = [tokens{:}]';
        if isstruct(X)
            vals = vals(idx(keep));
        else
            vals = cell(size(f));
            for k = 1:numel(f)
                vals{k} = X.(f{k});
            end
        end
    end

    if nargout>0
        nout = min(nargout,numel(vals));
        varargout = vals(1:nout);
        return
    end

    for k = 1:numel(f)
        if ~replace
            exists = evalin('caller',sprintf('exist(''%s'',''var'')',f{k}));
            if exists
                continue
            end
        end
        assignin('caller',f{k},vals{k});
    end
    if ~replace && ~isempty(notExtracted)
        warning('Variables not extracted: %s',strjoin(notExtracted,', '))
    end
    return
end

if iscell(X)
    if nargout>0
        nout = min(nargout,numel(X));
        varargout = X(1:nout);
        return
    end

    if isempty(names)
        error('Cell input requires names when no outputs are requested.')
    end

    if numel(names)~=numel(X)
        error('names must match cell size.')
    end

    for k = 1:numel(X)
        if ~replace
            exists = evalin('caller',sprintf('exist(''%s'',''var'')',names{k}));
            if exists
                continue
            end
        end
        assignin('caller',names{k},X{k});
    end
    return
end

error('Input must be struct or cell.')
