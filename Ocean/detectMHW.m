function [mhwevents, threshold, mhwmask] = detectMHW(sst, timevec, options)
%DETECTMHW Detect marine heatwave events following Hobday et al. (2016).
%
% Syntax
%   [mhwevents, threshold, mhwmask] = detectMHW(sst, timevec)
%   [...] = detectMHW(..., Mode="full")
%   [...] = detectMHW(..., Mode="points", Coords=coords, Points=points)
%   [...] = detectMHW(..., Mode="polygons", Coords=coords, Points=polygons)
%
% INPUT
%   sst       SST data: vector [1 x time], matrix [series x time],
%             or spatial array [lat x lon x time].
%   timevec   Datetime vector corresponding to the temporal dimension.
%
% OPTIONS
%   Mode      Processing mode: "full" (default), "points" or "polygons".
%   Clim      Climatological grouping: "q" (default) or "m".
%   Coords    Coordinate vectors {latvec, lonvec}.
%   Points    Query coordinates or polygon vertices.
%
% OUTPUT
%   mhwevents Marine heatwave events.
%   threshold 90th percentile threshold.
%   mhwmask   Logical mask identifying MHW days.
%
% REFERENCE
%   Hobday, A. J., et al. (2016). A hierarchical approach to defining
%   marine heatwaves. Progress in Oceanography, 141, 227–238.

arguments
    sst {mustBeNumeric}
    timevec datetime
    options.Mode (1,1) string {mustBeMember(options.Mode,["full","points","polygons"])} = "full"
    options.Clim (1,1) string {mustBeMember(options.Clim,["q","m"])} = "q"
    options.Coords cell = {}
    options.Points = []
end

if ~isvector(timevec)
    error('timevec must be a datetime vector.')
end

sstSize = size(sst);
timevec = timevec(:);
ntime = numel(timevec);
isVectorInput = isvector(sst);
% Extract time series
if ndims(sst) < 3
    if isvector(sst)
        data = reshape(sst,1,[]);
    else
        data = sst;
    end
    if size(data,2) ~= ntime
        error('The number of columns in sst must match timevec.')
    end
else
    [nlat,nlon,nt] = size(sst);
    if nt ~= ntime
        error('The third dimension of sst must match timevec.')
    end
    switch options.Mode
        case "full"
            data = reshape(sst,[],ntime);
        case "points"
            data = extractValues(sst,options.Coords,options.Points,mode="points");
        case "polygons"
            data = extractValues(sst,options.Coords,options.Points,mode="polygons",stat="mean");
    end
end

% Climatological periods
switch options.Clim
    case "q"
        periods = quarter(timevec);
    case "m"
        periods = month(timevec);
end

[groups,uniquePeriods] = findgroups(periods);
nSeries = size(data,1);
nPeriods = numel(uniquePeriods);

% Calculate threshold
validSeries = any(~isnan(data),2);
threshold = nan(nSeries,nPeriods);
for k = 1:nPeriods
    idx = groups == k;
    valid = validSeries & any(~isnan(data(:,idx)),2);
    threshold(valid,k) = prctile(data(valid,idx),90,2);
end

% Identify days exceeding the threshold
mhws = false(nSeries,ntime);
for k = 1:nPeriods
    idx = groups == k;
    mhws(:,idx) = data(:,idx) > threshold(:,k);
end

% Detect events
mhwmask = false(nSeries,ntime);
mhwevents = cell(nSeries,1);
timeNum = datenum(timevec);
for i = 1:nSeries
    serie = data(i,:);
    if ~validSeries(i)
        mhwevents{i} = table();
        continue
    end
    serieMhw = mhws(i,:);
    serieMhw(isnan(serie)) = false;
    ix = consecutive(double(serieMhw));
    ix = ix(serieMhw(ix(:,1)),:);
    duration = ix(:,3);
    starts = ix(:,1);
    ends = ix(:,2);
    valid = duration >= 5;
    starts = starts(valid);
    ends = ends(valid);
    duration = duration(valid);
    if isempty(starts)
        mhwevents{i} = table();
        continue
    end
    mhwevents{i} = table(dateToYMD(timeNum(starts+4)),'VariableNames',{'iniDate'});
    mhwevents{i}.endDate = dateToYMD(timeNum(ends));
    mhwevents{i}.days = duration-4;
    for k = 1:numel(starts)
        mhwmask(i,starts(k)+4:ends(k)) = true;
    end
end

% Restore output dimensions
if isVectorInput
    mhwevents = mhwevents{1};
    threshold = table(uniquePeriods(:),threshold(:),...
        'VariableNames',{'Periodo','Umbral'});
    mhwmask = reshape(mhwmask,sstSize);
elseif ndims(sst) == 3 && options.Mode == "full"
    mhwevents = reshape(mhwevents,nlat,nlon);
    threshold = reshape(threshold,nlat,nlon,nPeriods);
    mhwmask = reshape(mhwmask,nlat,nlon,ntime);
end
