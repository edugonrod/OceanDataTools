function xrec = reconstructPeriods(p,varargin)
%RECONSTRUCTPERIODS Reconstruct signal from selected harmonic periods
%
% xrec = reconstructPeriods(p)
% xrec = reconstructPeriods(p,k)
% xrec = reconstructPeriods(p,'period',plist)
% xrec = reconstructPeriods(p,'exclude',plist)
% xrec = reconstructPeriods(p,...,'mean',false)
% xrec = reconstructPeriods(p,...,'trend',false)
%
% Reconstructs signal using harmonic parameters from FINDPERIODS.

t = p.time(:);
per = p.period(:);
amp = p.amplitude(:);
pha = p.phase(:);

use = 1:numel(per);
plist = [];
exclude = [];
meanflag = true;
trendflag = p.hasTrend;

i = 1;
while i <= length(varargin)
    arg = varargin{i};
    if isnumeric(arg)
        use = arg(:)';
    elseif ischar(arg) || isstring(arg)
        switch lower(arg)
            case 'period'
                plist = varargin{i+1};
                i = i+1;
            case 'exclude'
                exclude = varargin{i+1};
                i = i+1;
            case 'mean'
                meanflag = varargin{i+1};
                i = i+1;
            case 'trend'
                trendflag = varargin{i+1};
                i = i+1;
            otherwise
                error('Unknown option: %s',arg)
        end
    end
    i = i+1;
end

if ~isempty(plist)
    if numel(per) > 1
        tol = min(diff(sort(per)))/2;
    else
        tol = per/1000;
    end

    ix = false(size(per));
    for k = 1:numel(plist)
        ix = ix | abs(per - plist(k)) <= tol;
    end
    use = find(ix);
    if isempty(use)
        warning('No requested periods found within tolerance.')
    end
end

if ~isempty(exclude)
    if numel(per) > 1
        tol = min(diff(sort(per)))/2;
    else
        tol = per/1000;
    end

    ix = false(size(per));
    for k = 1:numel(exclude)
        ix = ix | abs(per - exclude(k)) <= tol;
    end
    use = setdiff(use,find(ix));
    if isempty(use)
        warning('All harmonics excluded. Returning mean and/or trend only.')
    end
end

xrec = zeros(size(t));
for k = use
    xrec = xrec + amp(k)*cos(2*pi*t/per(k) - pha(k));
end

if meanflag
    xrec = xrec + p.mean;
end

if trendflag
    xrec = xrec + p.trend_intercept + p.trend_slope*t;
end

