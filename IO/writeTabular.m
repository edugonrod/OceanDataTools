function writeTabular(data,file,options)
%WRITETABULAR Write a MATLAB table to an ODT tabular file.
%
%   WRITETABULAR(DATA,FILE) writes DATA to FILE.
%
%   WRITETABULAR(DATA,FILE,Name=Value) specifies output options.
%
%   Name-Value arguments
%
%   metadata
%       Structure containing metadata to be stored in the file.
%       Each field is serialized as JSON on a single line.
%
%   Delimiter
%       Character or string used to separate columns.
%       Default: ","
%
%   Decimals
%       Number of decimal places for numeric columns.
%       Can be a scalar or a structure with column names as fields.
%       Unspecified numeric columns use 4 decimals.
%
%   DateFormat
%       Format used to write datetime columns.
%       Default: ", "
%
%   EXAMPLES
%
%       writeTabular(T,"data.csv")
%       writeTabular(T,"data.csv",Decimals=3)
%       writeTabular(T,"data.csv",Decimals=struct("SST",2,"CHL",5))
%       writeTabular(T,"data.csv",metadata=info)
%       writeTabular(T,"data.csv",DateFormat="yyyy-MM-dd")
%
%   OceanDataTools
%   EGR 2026

arguments
    data table
    file string
    options.header = true
    options.metadata struct = struct
    options.Delimiter string = ","
    options.Decimals = 4
    options.DateFormat string = ""
    options.KeepTime (1,1) logical = false % Deja solo dias
end

if strlength(options.Delimiter) == 0
    error("Delimiter cannot be empty.")
end

if isscalar(options.Decimals) && isnumeric(options.Decimals)
    if ~isfinite(options.Decimals) || options.Decimals < 0 || options.Decimals ~= fix(options.Decimals)
        error("Decimals must be a nonnegative integer.")
    end
elseif isstruct(options.Decimals) && isscalar(options.Decimals)
    fields = fieldnames(options.Decimals);
    for k = 1:numel(fields)
        value = options.Decimals.(fields{k});
        if ~isnumeric(value) || ~isscalar(value) || ~isfinite(value) || value < 0 || value ~= fix(value)
            error("Decimals for column '%s' must be a nonnegative integer.",fields{k})
        end
    end
else
    error("Decimals must be a nonnegative integer or a scalar structure.")
end

nCols = width(data);
headers = string(data.Properties.VariableNames);

if numel(unique(headers)) ~= nCols
    error("Column names must be unique.")
end

dataOut = data;
for k = 1:width(dataOut)
    if isnumeric(dataOut.(k)) && ~contains(lower(dataOut.Properties.VariableNames{k}),"time")
        n = 4;
        if isnumeric(options.Decimals)
            n = options.Decimals;
        elseif isfield(options.Decimals,dataOut.Properties.VariableNames{k})
            n = options.Decimals.(dataOut.Properties.VariableNames{k});
        end
        dataOut.(k) = round(dataOut.(k),n);
    elseif isdatetime(dataOut.(k))
        if ~options.KeepTime
            dataOut.(k) = dateshift(dataOut.(k),"start","day");
        end
        if strlength(options.DateFormat) > 0
            dataOut.(k) = string(dataOut.(k),options.DateFormat);
        end
    end
end
if isdatetime(dataOut.(k)) && strlength(options.DateFormat) > 0
    dataOut.(k) = string(dataOut.(k),options.DateFormat);
end

[~,~,ext] = fileparts(file);
if ext == ".xlsx"
    writetable(dataOut,file,Sheet="Data",WriteMode="overwrite", ...
        WriteVariableNames=options.header)
    if ~isempty(fieldnames(options.metadata))
        fields = fieldnames(options.metadata);
        values = strings(numel(fields),1);
        for k = 1:numel(fields)
            value = encodeMetadata(options.metadata.(fields{k}));
            values(k) = jsonencode(value);
        end
        metadata = table(string(fields),values,VariableNames=["Field","Value"]);
        writetable(metadata,file,Sheet="Metadata",WriteMode="overwritesheet")
    end
    return
end

if ~isempty(fieldnames(options.metadata))
    fid = fopen(file,"w");
    if fid < 0
        error("Could not open file '%s'.",file)
    end
    cleanup = onCleanup(@() fclose(fid));
    fprintf(fid,"# Metadata\n");
    fields = fieldnames(options.metadata);
    for k = 1:numel(fields)
        value = encodeMetadata(options.metadata.(fields{k}));
        fprintf(fid,"# %s: %s\n",fields{k},jsonencode(value));
    end
    fprintf(fid,"\n");
    clear cleanup
    writetable(dataOut,file,Delimiter=strip(options.Delimiter), ...
        WriteMode="append",WriteVariableNames=options.header)
else
    writetable(dataOut,file,Delimiter=options.Delimiter, ...
    WriteVariableNames=options.header)
end

    function value = encodeMetadata(value)
        if isdatetime(value)
            value = string(value,"yyyy-MM-dd'T'HH:mm:ss.SSS");
        elseif isduration(value)
            value = string(value);
        elseif iscategorical(value)
            value = string(value);
        elseif istable(value)
            value = table2struct(value);
            value = encodeMetadata(value);
        elseif istimetable(value)
            value = timetable2table(value);
            value = encodeMetadata(value);
        elseif isstruct(value)
            fields = fieldnames(value);
            for j = 1:numel(value)
                for m = 1:numel(fields)
                    value(j).(fields{m}) = encodeMetadata(value(j).(fields{m}));
                end
            end
        elseif iscell(value)
            for j = 1:numel(value)
                value{j} = encodeMetadata(value{j});
            end
        end
    end
end
