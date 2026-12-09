function ref = getReferenceVector(vars,opts)
%GETREFERENCEVECTOR Determine a reference vector from a vector field.
%
% REF = GETREFERENCEVECTOR(VARS) determines a reference vector from the
% vector components contained in VARS.
%
% REF = GETREFERENCEVECTOR(VARS,method=METHOD) specifies the criterion
% used to determine the reference magnitude. Available methods are:
%
%     "max"         Maximum magnitude.
%     "mean"        Mean magnitude.
%     "median"      Median magnitude.
%     "percentile"  User-defined percentile.
%     "manual"      User-defined magnitude.
%
% REF = GETREFERENCEVECTOR(...,threshold=VALUE) specifies either the
% percentile value or the magnitude threshold, depending on the selected
% method.
%
% REF = GETREFERENCEVECTOR(...,reference=REFERENCE) specifies whether to
% return the first or all vectors that meet the threshold. Available
% options are:
%
%     "first"       First vector that meets the threshold.
%     "all"         All vectors that meet the threshold.
%
% Input arguments
%     vars          Cell array containing the vector components:
%
%                       {u,v}
%                       {u,v,w}
%
% Name-value arguments
%     method        Method used to compute the reference magnitude.
%     threshold     Threshold or percentile value.
%     magRef        Reference magnitude. If NaN, the magnitude is selected
%                   automatically from a predefined sequence.
%     reference     Reference selection mode: "first" or "all".
%
% Output arguments
%     ref           Structure containing the reference information:
%
%                       method      Method used to determine the magnitude.
%                       threshold   Magnitude threshold.
%                       magRef      Reference magnitude.
%                       u           Reference u component(s).
%                       v           Reference v component(s).
%                       w           Reference w component(s), if applicable.
%                       idx         Linear indices of selected vectors.
%                       n           Number of selected vectors.
%
% Notes
%     If magRef is not specified, the reference magnitude is selected from
%     a predefined sequence of values (0.1, 0.25, 0.5, 1, 2, 5, ...)
%     spanning several orders of magnitude. The closest value to the
%     computed threshold is selected.
%
%     If magRef is specified, its value is used as the reference magnitude.
%
% Example
%
%     ref = getReferenceVector({u,v},method="percentile",threshold=95);
%
%     ref = getReferenceVector({u,v},magRef=2);
%
% See also QUIVER, QUIVER3
%
% EGR 20260909 + IA help

arguments
    vars cell
    opts.Method = "max"
    opts.Threshold = NaN
    opts.Reference = "first"
    opts.MagRef = NaN
end

mustBeMember(lower(string(opts.Method)),["max","mean","median","percentile","manual"])
mustBeMember(lower(string(opts.Reference)),["first","all"])

mag = zeros(size(vars{1}));
for i = 1:numel(vars)
    mag = mag + vars{i}.^2;
end
mag = sqrt(mag);

switch lower(string(opts.Method))
    case "max"
        threshold = max(mag,[],'all','omitnan');
    case "mean"
        threshold = mean(mag,'all','omitnan');
    case "median"
        threshold = median(mag,'all','omitnan');
    case "percentile"
        magValid = mag(~isnan(mag));
        if isempty(magValid)
            threshold = NaN;
        else
            threshold = prctile(magValid,opts.threshold);
        end
    case "manual"
        threshold = max(mag,[],'all','omitnan');
end

if ~isnan(opts.MagRef) && opts.MagRef == 0 && threshold ~= 0
    error("magRef must be greater than zero when threshold is nonzero.")
end

if isnan(opts.MagRef)
    if threshold == 0
        MagRef = 0;
    else
        refvec = [0.1;0.25;0.5;1;2;5;10;20;50;100;200;500;1000];
        [~,idxRef] = min(abs(refvec-threshold));
        MagRef = refvec(idxRef);
    end
else
    MagRef = opts.MagRef;
end

if strcmpi(string(opts.Method),"manual")
    idx = find(mag == threshold);
else
    idx = find(mag >= threshold);
end
ref.Method = opts.Method;
ref.Threshold = threshold;
ref.MagRef = MagRef;
ref.idx = idx;
ref.n = numel(idx);
if isempty(idx) || isnan(threshold) || threshold == 0
    ref.u = [];
    ref.v = [];
    if numel(vars) == 3
        ref.w = [];
    end
    return
end

if strcmpi(string(opts.Reference),"first")
    idx = idx(1);
end

factor = MagRef / threshold;
ref.u = vars{1}(idx) * factor;
ref.v = vars{2}(idx) * factor;
if numel(vars) == 3
    ref.w = vars{3}(idx) * factor;
end
