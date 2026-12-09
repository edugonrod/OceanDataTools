function result = basicStats(data, dims, options)
% basicStats Calculate basic statistics along selected dimensions.
%
%   result = basicStats(data,dims)
%   result = basicStats(data,dims,Stat=stat)
%   result = basicStats(data,dims,Indices=indices)
%
%   Computes mean, median, standard deviation, minimum, maximum, sum,
%   or range along the dimensions specified by dims. NaN values are
%   ignored. If Indices is omitted, all elements of the selected
%   dimensions are used.
%
%   For a single dimension, Indices can be a numeric vector. For
%   multiple dimensions, use a cell array with one index vector per
%   dimension.
%
%   Examples:
%       result = basicStats(data,3,Indices=1:31,Stat="mean");
%       result = basicStats(data,[3 4],Indices={1:31,1:10},Stat="max");
%
%   EGR 202610 + IA help
arguments
    data
    dims
    options.Stat = "mean"
    options.Indices = []
end

stat = lower(options.Stat);
dims = dims(:)';
if isempty(options.Indices)
    indices = cell(size(dims));
    for k = 1:numel(dims)
        indices{k} = 1:size(data,dims(k));
    end
elseif isscalar(dims)
    indices = {options.Indices};
else
    indices = options.Indices;
end
if numel(indices) ~= numel(dims)
    error('The number of index sets must match the number of dimensions.')
end
[dims,order] = sort(dims,'descend');
indices = indices(order);

if ~ismember(stat,["mean","median","std","min","max","range","sum"])
    error('Stat must be "mean", "median", "std", "min", "max", "range", or "sum".')
end

for k = 1:numel(dims)
    dim = dims(k);
    idx = indices{k};
    subs = repmat({':'},1,ndims(data));
    subs{dim} = idx;
    data = data(subs{:});
    switch stat
        case "mean"
            data = mean(data,dim,'omitnan');
        case "median"
            data = median(data,dim,'omitnan');
        case "std"
            data = std(data,0,dim,'omitnan');
        case "min"
            data = min(data,[],dim,'omitnan');
        case "max"
            data = max(data,[],dim,'omitnan');
        case "sum"
            data = sum(data,dim,'omitnan');
        case "range"
            data = max(data,[],dim,'omitnan') - min(data,[],dim,'omitnan');
    end
end
result = data;
