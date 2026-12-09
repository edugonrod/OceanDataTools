function y=smoothfilter(x,type,param)
%SMOOTHFILTER Signal smoothing/filtering
%   Y=SMOOTHFILTER(X,TYPE,PARAM)
%
%   TYPE:
%       'hann'         Repeated Hanning-like smoothing
%       'godin'        Godin triple moving-average filter
%       'moving'       Moving average
%       'gauss'        Gaussian smoothing
%       'sgolay'       Savitzky-Golay smoothing
%       'lanczoslow'   Lanczos low-pass
%       'lanczoshigh'  Lanczos high-pass
%       'lanczosband'  Lanczos band-pass
%       'lanczosstop'  Lanczos band-stop
%
%   PARAM:
%       hann         npass
%       godin        n
%       moving       window
%       gauss        window
%       sgolay       order
%       lanczoslow   [window cutoff]
%       lanczoshigh  [window cutoff]
%       lanczosband  [window low high]
%       lanczosstop  [window low high]
%
%   NOTES:
%       - Lanczos windows must be odd
%       - Frequencies are normalized to Nyquist
%       - cutoff/high/low must satisfy 0<f<0.5
%
%   EXAMPLES:
%       y=smoothfilter(x,'moving',5);
%       y=smoothfilter(x,'godin',24);
%       y=smoothfilter(x,'lanczoslow',[41 0.1]);
%       y=smoothfilter(x,'lanczoshigh',[41 0.1]);
%       y=smoothfilter(x,'lanczosband',[81 0.03 0.1]);
%       y=smoothfilter(x,'lanczosstop',[81 0.03 0.1]);

if nargin<2||isempty(type)
    type='moving';
end

if nargin<3||isempty(param)
    param=3;
end
x=x(:);

switch lower(type)
case 'hann'
    y=x;
    for k=1:param
        y=smoothdata(y,'gaussian',3);
    end
case 'godin'
    n=param;
    y=smoothdata(x,'movmean',n);
    y=smoothdata(y,'movmean',n);
    y=smoothdata(y,'movmean',n+1);
case 'moving'
    y=smoothdata(x,'movmean',param);
case 'gauss'
    y=smoothdata(x,'gaussian',param);
case 'sgolay'
    y=smoothdata(x,'sgolay',param);
case {'lanczoslow','lanczoshigh','lanczosband','lanczosstop'}
    win=param(1);
    if mod(win,2)==0
        error('Lanczos window must be odd')
    end
    m=(win-1)/2;
    n=-m:m;
    w=sinc(n/m);
    switch lower(type)
    case {'lanczoslow','lanczoshigh'}
        fc=param(2);
        h=2*fc*sinc(2*fc*n);
        h=h.*w;
        h=h/sum(h);
    case {'lanczosband','lanczosstop'}
        f1=param(2);
        f2=param(3);
        h1=2*f1*sinc(2*f1*n);
        h2=2*f2*sinc(2*f2*n);
        h=(h2-h1).*w;
        h=h/sum(abs(h));
    end
    if contains(lower(type),'high')||contains(lower(type),'stop')
        h=-h;
        h(m+1)=h(m+1)+1;
    end
    y=conv(x,h,'same');
    otherwise
    error('Unknown filter type: %s',type)
end
