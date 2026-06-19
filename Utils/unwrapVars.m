function varargout = unwrapVars(X,replace,exclude,names)
%UNPACK Extract contents from struct or cell

if nargin<2 || isempty(replace)
    replace = false;
end
if nargin<3 || isempty(exclude)
    exclude = {};
end
if nargin<4
    names = {};
end

if isstruct(X)
    f = fieldnames(X);
    vals = struct2cell(X);
    if ~isempty(exclude)
        keep = ~ismember(f,exclude);
        f = f(keep);
        vals = vals(keep);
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



