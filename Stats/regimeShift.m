function R = regimeShift(data,timevec,method)


if nargin<2
    error('Data and timevec are required.')
end

if nargin<3 || isempty(method)
    method = "pettitt";
end

if ~(isvector(data) && isvector(timevec))
    error('Data and timevec must be vectors.')
end

if ~isdatetime(timevec)
    error('timevec must be a datetime vector.')
end

data = data(:);
timevec = timevec(:);

if any(isnan(data))
    error('Data contains NaN values.')
end

if numel(data)~=numel(timevec)
    error('Data and timevec must have the same number of elements.')
end

if any(diff(timevec)<days(1))
    error('Minimum time resolution is one day.')
end

timevec = datetime(year(timevec),month(timevec),day(timevec));

if any(diff(timevec)==days(0))
    error('timevec contains duplicated dates or has sub-daily resolution.')
end

if any(diff(timevec)<days(0))
    error('timevec must be strictly increasing.')
end

dt = median(diff(timevec));
if days(dt)>=28 && days(dt)<=31
    resolution = "monthly";
elseif days(dt)>=365 && days(dt)<=366
    resolution = "annual";
else
    error('Only monthly and annual time series are supported.')
end

alpha = 0.05;
regimeLength = 6;
n = numel(data);
shiftIndex = [];
statistic = [];
p = [];
U = [];
l = regimeLength;
switch lower(method)
    case "pettitt"
        U = zeros(n-1,1);
        for t = 1:n-1
            x1 = data(1:t);
            x2 = data(t+1:n);
            U(t) = sum(sign(x1-x2'),'all');
        end

        [K,idx] = max(abs(U));
        statistic = K;
        p = min(1,2*exp(-6*K^2/(n^3+n^2)));
        if p<alpha
            shiftIndex = idx+1;
        else
            shiftIndex = [];
        end

    case "rodionov"
        tcrit = tinv(1-alpha/2,2*l-2);
        i = l+1;
        while i<=n-l
            rsi = 0;
            x1 = data(i-l:i-1);
            x2 = data(i:i+l-1);
            m = mean(x1);
            s = sqrt((var(x1)+var(x2))/2);
            diffCrit = tcrit*sqrt(2*s^2/l);
            if data(i)>m+diffCrit
                m2 = m+diffCrit;
                rsi = 0;
                for j = i:i+l-1
                    rsi = rsi+(data(j)-m2)/(l*s);
                    if rsi<0
                        break
                    end
                end

            elseif data(i)<m-diffCrit
                m2 = m-diffCrit;
                rsi = 0;
                for j = i:i+l-1
                    rsi = rsi+(m2-data(j))/(l*s);
                    if rsi<0
                        break
                    end
                end
            end
            if rsi>0
                shiftIndex(end+1)=i;
                i = i+l;
            else
                i = i+1;
            end
        end
    otherwise
        error('Unknown method "%s".',method)
end

R.method = lower(method);
R.shiftIndex = shiftIndex;
R.nShift = numel(shiftIndex);
R.shiftTime = timevec(shiftIndex);
R.statistic = statistic;
R.p = p;
R.significant = p<alpha;
R.U = U;

if R.nShift==0
    return
end
