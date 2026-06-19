function updateClimatology(matfile, list, reader, force)
% UPDATECLIMATOLOGY Update an incremental monthly climatology dataset.
%
%   updateclimatology(matfile, list, reader)
%   updateclimatology(matfile, list, reader, force)
%
% Updates an existing climatology file created with INITCLIMATOLOGY by
% incorporating new data files. The function processes only the months
% that require updating, avoiding unnecessary recomputation.
%
% INPUTS
%   matfile
%       MAT file previously created by INITCLIMATOLOGY.
%
%   list
%       List of data files to incorporate into the climatology.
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
%   The function updates an existing climatology by:
%
%       • Identifying which months require processing
%       • Processing only missing or incomplete months
%       • Avoiding reprocessing months already completed
%       • Allowing previously incomplete months to be completed
%       • Updating CumStats accumulators
%       • Updating the coverage table (monthTab)
%       • Recomputing omitted months automatically
%       • Preserving temporal traceability of processed data
%
% OUTPUT FILE CONTENTS
%   The MAT file is updated with:
%
%       climatology
%           Monthly mean climatology (lat × lon × 12).
%
%       stats
%           1×12 array of CumStats objects used for incremental updates.
%
%       monthTab
%           Table describing temporal coverage of processed months.
%
%       dailyTimevec
%           Vector containing all processed daily timestamps.
%
%       omitTable
%           Table listing months with incomplete data coverage.
%
%       lonvec, latvec
%           Spatial grid vectors associated with the climatology.
%
% NOTES
%   • The spatial grid of new data must match the existing climatology.
%   • Only months not yet processed are evaluated.
%   • cumStats allows incremental updates without recomputing all data.
%
% SEE ALSO
%   INITCLIMATOLOGY, CUMSTATS
%
% EGR

if nargin < 4
    force = false;
end

load(matfile,'stats','monthTab','dailyTimevec','lonvec','latvec')
dates = getDatesFromfiles(list);
yy = year(dates);
mm = month(dates);
ym = unique([yy mm],'rows');

% ===== procesar solo los necesarios =====
progressbar('Updating climatology')
ymProc = [];
for k = 1:size(ym,1)
    y = ym(k,1);
    m = ym(k,2);
    nDaysMonth = eomday(y,m);
    ix = monthTab.year == y & monthTab.month == m;
    if any(ix)
        if monthTab.ndays(ix) >= nDaysMonth
            continue
        end
    end
    ymProc(end+1,:) = [y, m];
end
nMonths = size(ymProc,1);

for k = 1:size(ymProc,1)
    y = ymProc(k,1);
    m = ymProc(k,2);
    ixFile = yy == y & mm == m;
    monthList = list(ixFile);
    nDaysMonth = eomday(y,m);
    ix = monthTab.year == y & monthTab.month == m;

    [data,lonNew,latNew,timevec] = reader(monthList);
    if ~isequal(lonNew,lonvec) || ~isequal(latNew,latvec)
        error('Spatial grid does not match existing climatology.')
    end
    datesAdd = setdiff(unique(timevec(:)),dailyTimevec);

    if isempty(datesAdd)
        disp(['Month already processed: ' num2str(y) '-' sprintf('%02d',m)])
        clear data timevec
        continue
    end

    ixAdd = ismember(timevec,datesAdd);
    timevec = timevec(ixAdd);

    if ndims(data) == 3
        data = data(:,:,ixAdd);
    else
        data = data(:,ixAdd);
    end

    nd = numel(unique(timevec));
    coverage = nd / nDaysMonth;

    if nd < nDaysMonth && ~force
        disp(['Skipped incomplete month: ' num2str(y) '-' sprintf('%02d',m) ...
            ' (' num2str(nd) '/' num2str(nDaysMonth) ')'])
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

    if any(ix)
        monthTab.ndays(ix) = monthTab.ndays(ix) + nd;
        nNew = monthTab.ndays(ix);
    else
        monthTab = [monthTab; {y,m,nd}];
        nNew = nd;
    end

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
nDaysMonth = eomday(monthTab.year,monthTab.month);
ix = monthTab.ndays < nDaysMonth;
omitTable = monthTab(ix,:);
omitTable.daysInMonth = nDaysMonth(ix);
omitTable.coverage = omitTable.ndays ./ omitTable.daysInMonth;

nx = length(latvec);
ny = length(lonvec);
climatology = nan(nx,ny,12);

for m = 1:12
    if ~isempty(stats(m).count)
        climatology(:,:,m) = stats(m).cmean;
    end
end
progressbar(1)
save(matfile,'climatology','stats','monthTab','dailyTimevec','omitTable','lonvec','latvec','-v7.3')
disp('Update completed')
