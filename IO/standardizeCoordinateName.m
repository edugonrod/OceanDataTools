function name = standardizeCoordinateName(name)

switch lower(string(name))
    case {'lon','longitude','x','lonvec'}
        name = "lonvec";
    case {'lat','latitude','y','latvec'}
        name = "latvec";
    case {'depth','z','level','lev','depthvec'}
        name = "depthvec";
    case {'time','t','timevec'}
        name = "timevec";
end
