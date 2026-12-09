function T = convertToTabular(X,varNames)
narginchk(2,2)
if istabular(X)
    if istimetable(X)
        T = timetable2table(X);
    else
        T = X;
    end
elseif ismatrix(X)
    T = array2table(X);
else
    error("Input data must be either a tabular object or a matrix.")
end
if numel(varNames)~=width(T)
    error("The number of variable names must match the number of table columns.")
end
T.Properties.VariableNames = cellstr(varNames);
for k = 1:width(T)
    T.Properties.VariableNames{k} = standardizeCoordinateName(T.Properties.VariableNames{k});
end
if numel(unique(T.Properties.VariableNames))~=width(T)
    error("Variable names must be unique.")
end
coordNames = ["timevec","depthvec","latvec","lonvec"];
isCoord = ismember(string(T.Properties.VariableNames),coordNames);
if sum(isCoord)==0
    error("A coordinate variable is required.")
end
if sum(isCoord)>1
    error("Only one coordinate variable is allowed.")
end
T = T(:,[find(isCoord) find(~isCoord)]);
coordName = T.Properties.VariableNames{1};
switch coordName
    case "timevec"
        if ~isdatetime(T.timevec)
            error("timevec must be a datetime array.")
        end
    case {"depthvec","latvec","lonvec"}
        if ~isnumeric(T{:,1})
            error("%s must be numeric.",coordName)
        end
end
