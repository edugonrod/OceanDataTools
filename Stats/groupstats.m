function [gstats, ixall, ixgrp] = groupstats(grps, dats, stat)
%GROUPSTATS Compute statistics for grouped data.
%
%   GSTATS = GROUPSTATS(GRPS) returns the number of elements in each group
%   defined by GRPS.
%
%   GSTATS = GROUPSTATS(GRPS,DATS) computes the mean of DATS for each group.
%
%   GSTATS = GROUPSTATS(GRPS,DATS,STAT) computes the statistic specified by
%   STAT for each group.
%
%   [GSTATS,IXALL] = GROUPSTATS(...) also returns global indices associated 
%   with the computed statistic. For 'max' and 'min', IXALL contains the 
%   global index of the element where the extreme value occurs within each 
%   group.
%
%   [GSTATS,IXALL,IXGRP] = GROUPSTATS(...) for 'max' and 'min' also returns
%   IXGRP, the position of the extreme value WITHIN each group.
%   For other statistics, IXGRP is empty.
%
%   INPUTS
%
%   GRPS    Vector or matrix defining group membership. Rows with identical
%           values belong to the same group.
%
%   DATS    Data vector used to compute statistics. Must have the same
%           number of elements as GRPS. If empty ([]), counts are computed.
%
%   STAT    Statistic to compute. Options include:
%
%           'sum'      Sum of values
%           'count'    Number of elements in each group
%           'mean'     Mean value (default)
%           'max'      Maximum value
%           'min'      Minimum value
%           'std'      Standard deviation
%           'median'   Median value
%           'bounds'   First and last indices of each group
%
%   OUTPUTS
%
%   GSTATS  Table containing group statistics.
%        The table includes the grouping variables and one column
%        containing the requested statistic.
%
%   IXALL   Global index information for each group.
%           For 'max' and 'min', IXALL gives the index in the original data
%           where the extreme value occurs.
%           For 'bounds', IXALL is empty (information is in GSTATS).
%           For other statistics, returns [].
%
%   IXGRP   For 'max' and 'min', gives the position WITHIN each group
%           (1 = first element of the group, 2 = second, etc.).
%           For other statistics, returns [].
%
%   EXAMPLES
%       grps = [1 1 2 2 2 3];
%       dats = [5 7 3 4 6 2];
%       
%       % Mean per group
%       groupstats(grps,dats,'mean')
%
%       % Maximum value and global index
%       [g, ixall] = groupstats(grps,dats,'max')
%
%       % Maximum with local index within each group
%       [g, ixall, ixgrp] = groupstats(grps,dats,'max')
%
%       % Count elements per group
%       groupstats(grps)
%
%   SEE ALSO
%       UNIQUE, ACCUMARRAY, SPLITAPPLY, GROUPCONTS
%  EGR 20241017

% Handle input cases
if nargin == 1
    % groupstats(grps) -> count
    dats = ones(size(grps));
    stat = 'sum';
elseif nargin == 2
    if ischar(dats) || isstring(dats)
        % groupstats(grps, 'mean') -> stats on grps itself
        stat = dats;
        dats = grps;
    elseif isempty(dats)
        % groupstats(grps, []) -> count with ones
        dats = ones(size(grps));
        stat = 'sum';
    else
        % groupstats(grps, dats) -> default to mean
        stat = 'mean';
    end
elseif nargin == 3 && isempty(dats)
    % groupstats(grps, [], 'sum') -> count with ones
    dats = ones(size(grps));
end

[unique_grps, ~, id] = unique(grps, 'rows', 'stable');

switch lower(stat)
    case 'sum'
        stats = accumarray(id, dats);
        ixall = accumarray(id, 1);
        ixgrp = [];
    case 'count'
        stats = accumarray(id, 1);
        ixall = [];
        ixgrp = [];
    case 'mean'
        stats = accumarray(id, dats, [], @nanmean);
        ixall = accumarray(id, 1);
        ixgrp = [];
    case 'max'
        stats = accumarray(id, dats, [], @nanmax);
        ixall = accumarray(id, (1:numel(dats))', [], ...
            @(indices) indices(find(dats(indices) == max(dats(indices)), 1)));
        if nargout > 2
            ixgrp = splitapply(@(x) find(x == max(x), 1), dats, id);
        else
            ixgrp = [];
        end
    case 'min'
        stats = accumarray(id, dats, [], @nanmin);
        ixall = accumarray(id, (1:numel(dats))', [], ...
            @(indices) indices(find(dats(indices) == min(dats(indices)), 1)));
        if nargout > 2
            ixgrp = splitapply(@(x) find(x == min(x), 1), dats, id);
        else
            ixgrp = [];
        end
    case 'std'
        stats = accumarray(id, dats, [], @nanstd);
        ixall = accumarray(id, 1);
        ixgrp = [];
    case 'median'
        stats = accumarray(id, dats, [], @nanmedian);
        ixall = accumarray(id, 1);
        ixgrp = [];
    case 'bounds'
        [~, f] = unique(grps, 'rows', 'first');
        [~, l] = unique(grps, 'rows', 'last');
        gstats = table(unique(grps), f, l);
        gstats.Properties.VariableNames = {'grps', 'first', 'last'};
        ixall = [];
        ixgrp = [];
        return    
    otherwise
        error('Statistic not supported: %s', stat);
end

% Table output
if size(unique_grps,2) == 1
    gstats = table(unique_grps, stats);
    gstats.Properties.VariableNames = {'grps', stat};
else
    gstats = array2table(unique_grps);
    gstats.(stat) = stats;
end
