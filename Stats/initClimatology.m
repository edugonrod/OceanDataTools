function initClimatology(varname, list, reader, force)
% INITCLIMATOLOGY Initialize an incremental monthly climatology dataset.
%
%   INITCLIMATOLOGY(varname, list, reader)
%   INITCLIMATOLOGY(varname, list, reader, force)
%
% Creates a MAT file containing a monthly climatology and the associated
% incremental statistics required for future updates.
%
% The output file contains:
%   climatology     - monthly climatology (mean values)
%   stats           - 1x12 array of CumStats objects (one per month)
%   monthTab        - table describing the processed months
%   omitTable       - table listing incomplete months
%   dailyTimevec    - vector of processed daily timestamps
%   lonvec          - longitude vector
%   latvec          - latitude vector
%
% INPUTS
%   varname
%       Prefix of the output MAT file. The resulting file will be saved as:
%
%           varname_climatology.mat
%
%   list
%       List of files to process.
%
%   reader
%       Function handle used to read the data files. It must return:
%
%           [data, lonvec, latvec, timevec]
%
%       where DATA is typically a 3-D array (lat × lon × time).
%
%   force
%       Logical flag controlling the inclusion of incomplete months.
%
%           false (default)  incomplete months are ignored
%           true             allows inclusion after manual confirmation
%
% DESCRIPTION
%   The function builds a monthly climatology by processing data month by
%   month. Each month's data are accumulated using CumStats objects, which
%   allow incremental updates without reprocessing all previous data.
%
%   The routine:
%
%       • Processes data month by month
%       • Supports multiple years of data
%       • Verifies monthly completeness using the time vector
%       • Initializes CumStats accumulators for each calendar month
%       • Produces a MAT file ready for incremental updates
%
% OUTPUT FILE CONTENTS
%   climatology
%       3-D array (lat × lon × 12) containing the monthly mean climatology.
%
%   stats
%       1×12 array of CumStats objects used to accumulate statistics for
%       each month of the year.
%
%   monthTab
%       Table listing the processed months and their temporal coverage.
%
%   omitTable
%       Table listing months excluded due to incomplete data coverage.
%
%   dailyTimevec
%       Vector containing all processed daily timestamps.
%
%   lonvec, latvec
%       Spatial coordinate vectors associated with the data grid.
%
% NOTES
%   The generated MAT file is intended for incremental climatology updates
%   as new data become available, without recomputing the entire dataset.
%
% EGR 20260306

if nargin < 4
    force = false;
end

dates = getDatesFromfiles(list);
yy = year(dates);
mm = month(dates);
ym = unique([yy mm],'rows');

monthTab = table([],[],[], ...
    'VariableNames',{'year','month','ndays'});

omitTable = table([],[],[],[],[], ...
    'VariableNames',{'year','month','ndays','daysInMonth','coverage'});

stats(12) = cumStats;
dailyTimevec = datetime.empty(0,1);
nMonths = size(ym,1);
progressbar('Processing climatology')
for k = 1:size(ym,1)
    y = ym(k,1);
    m = ym(k,2);
    ixFile = yy == y & mm == m;
    monthList = list(ixFile);
    nDaysMonth = eomday(y,m);

    [data,lonvec,latvec,timevec] = reader(monthList);
    nd = numel(unique(timevec));
    coverage = nd / nDaysMonth;
    if nd < nDaysMonth && ~force
        disp(['Skipped incomplete month: ' num2str(y) '-' sprintf('%02d',m) ...
            ' (' num2str(nd) '/' num2str(nDaysMonth) ')'])
        omitTable = [omitTable; {y,m,nd,nDaysMonth,coverage}];
        clear data timevec
        continue
    end

    if force && coverage < 0.8
        warning(['Low coverage detected: ' num2str(y) '-' sprintf('%02d',m) ...
            ' (' sprintf('%.1f%%',coverage*100) ')'])
        resp = input('Include this month anyway? [y/N]: ','s');
        if ~strcmpi(resp,'y')
            disp('Month skipped due to low coverage.')
            clear data timevec
            continue
        end
    end

    if isempty(stats(m).count)
        stats(m) = cumStats(data);
    else
        stats(m) = stats(m).update(data);
    end
    stats = stats(:);
    
    monthTab = [monthTab; {y,m,nd}];
    if nd < nDaysMonth
        disp(['Added incomplete month: ' num2str(y) '-' sprintf('%02d',m)])
    else
        disp(['Added month: ' num2str(y) '-' sprintf('%02d',m)])
    end
    dailyTimevec = unique([dailyTimevec; timevec(:)]);
    clear data timevec
    progressbar(k/nMonths)
end

monthTab = sortrows(monthTab,{'year','month'});
omitTable = sortrows(omitTable,{'year','month'});

nx = length(latvec);
ny = length(lonvec);
climatology = nan(nx,ny,12);

for m = 1:12
    if ~isempty(stats(m).count)
        climatology(:,:,m) = stats(m).cmean;
    end
end
progressbar(1)
outfile = [varname '_climatology.mat'];
save(outfile,'climatology','stats','monthTab','omitTable', 'dailyTimevec','lonvec','latvec','-v7.3')
