function fronts = detectFronts(field,lonvec,latvec,varargin)
% detectFronts Detect ocean fronts using several algorithms
%
% fronts = detectFronts(field,lonvec,latvec)
% fronts = detectFronts(...,'method','canny')
% fronts = detectFronts(...,'threshold',T)
%
% METHODS
%   canny           Edge detection (default, robust for SST)
%   gradient        Gradient magnitude threshold
%   gradient_clean  Gradient + morphological cleaning
%   sobel           Gradient threshold optimized for filamentary structures
%   tensor          Structure tensor coherence
%
% OceanDataTools
% 20160306 EGR + IA help

method = 'canny';
threshold = [];
sigma = [];

k = 1;
while k <= numel(varargin)
    switch lower(varargin{k})
        case 'method'
            method = varargin{k+1};
        case 'threshold'
            threshold = varargin{k+1};
        case 'sigma'
            sigma = varargin{k+1};
    end
    k = k + 2;
end

method = lower(method);
validmethods = {'canny','gradient','gradient_clean','sobel','tensor'};
if ~any(strcmp(method,validmethods))
    error('detectfronts:UnknownMethod',...
        'Unknown method "%s". Available methods: %s',...
        method,strjoin(validmethods,', '))
end

switch method
    case {'gradient','gradient_clean'}
        [gx,gy] = geogradient(field,lonvec,latvec);
        gradmag = hypot(gx,gy);
        if isempty(threshold)
            threshold = autoThreshold(gradmag,90);
        end
        mask = gradmag >= threshold;
        if strcmp(method,'gradient_clean')
            if license('test','image_toolbox')
                mask = bwareaopen(mask,4);
                mask = imclose(mask,strel('disk',1));
            else
                mask = conv2(double(mask),ones(3),'same') > 4;
            end
        end

    case 'sobel'
        [gx,gy] = geogradient(field,lonvec,latvec);
        gradmag = hypot(gx,gy);
        if isempty(threshold)
            threshold = autoThreshold(gradmag,90);
        end
        mask = gradmag >= threshold;
    case 'tensor'
        [gx,gy] = geogradient(field,lonvec,latvec);
        Jxx = gx.^2;
        Jyy = gy.^2;
        Jxy = gx.*gy;
        h = ones(5)/25;
        Jxx = conv2(Jxx,h,'same');
        Jyy = conv2(Jyy,h,'same');
        Jxy = conv2(Jxy,h,'same');
        lambda1 = (Jxx+Jyy)/2 + sqrt(((Jxx-Jyy)/2).^2 + Jxy.^2);
        lambda2 = (Jxx+Jyy)/2 - sqrt(((Jxx-Jyy)/2).^2 + Jxy.^2);
        coherence = (lambda1-lambda2)./(lambda1+lambda2);
        if isempty(threshold)
            threshold = autoThreshold(coherence,90);
        end
        mask = coherence >= threshold;
    case 'canny'
        if ~license('test','image_toolbox')
            error('Canny method requires Image Processing Toolbox.')
        end
        if isempty(sigma)
            sigma = 1.5;
        end
        fieldf = imgaussfilt(field,sigma);

        if isempty(threshold)
            threshold = 0.2;
        end
        mask = edge(fieldf,'Canny',threshold);
        mask = bwareaopen(mask,5);
end

fronts.mask = mask;
fronts.method = method;
fronts.threshold = threshold;
fronts.lon = lonvec;
fronts.lat = latvec;

function t = autoThreshold(x,p)
x = x(~isnan(x));
t = prctile(x,p);