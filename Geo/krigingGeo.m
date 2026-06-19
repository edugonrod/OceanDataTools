function [Zi, VarZ] = krigingGeo(lat, lon, Z, lati, loni, options)
% KRIGINGGEO Gaussian Process kriging interpolation for geographic data.
%
%   Zi = krigingGeo(lat, lon, Z, lati, loni)
%   [Zi, VarZ] = krigingGeo(lat, lon, Z, lati, loni, options)
%
% Performs spatial interpolation using Gaussian Process Regression (GPR),
% equivalent to kriging with a specified covariance kernel. The method
% predicts values at new geographic locations and optionally returns the
% prediction variance.
%
% INPUT
%
%   lat, lon, Z
%       Column vectors containing observation coordinates and values.
%
%   lati, loni
%       Coordinates where interpolation is evaluated.
%
%       These can be vectors or matrices (e.g. meshgrid outputs).
%
%   options
%       Structure containing optional parameters:
%
%       .Kernel
%           Covariance kernel used by the GPR model:
%
%               'squaredexponential' (default)
%               'exponential'
%               'matern32'
%               'matern52'
%               'rationalquadratic'
%
%       .Standardize
%           Logical flag indicating whether predictors are
%           standardized before training (default true).
%
%       .Noise
%           Standard deviation of observation noise.
%
%           If empty:
%
%               0.1 * std(Z)
%
%           is used.
%
%       .BlockSize
%           Number of prediction points processed per block
%           during evaluation.
%
%           Default = 1000
%
%           Useful for large grids.
%
%       .Verbose
%           Logical flag controlling progress messages
%           (default false).
%
% OUTPUT
%
%   Zi
%       Interpolated values at locations (lati, loni).
%
%       The output has the same size as lati and loni.
%
%   VarZ
%       Prediction variance estimated by the Gaussian
%       process model.
%
% DESCRIPTION
%
%   The function fits a Gaussian Process Regression (GPR)
%   model using the Statistics and Machine Learning Toolbox
%   and predicts values at new geographic locations.
%
%   Coordinates are internally converted from degrees to
%   approximate kilometers:
%
%       x = lon * cos(mean(lat)) * 111
%       y = lat * 111
%
%   allowing the covariance kernel to operate in a more
%   geographically meaningful distance space.
%
%   Predictions are performed in blocks to reduce memory
%   usage when interpolating large grids.
%
% NOTES
%
%   • Requires the Statistics and Machine Learning Toolbox.
%
%   • NaN values in input observations are automatically
%     removed.
%
%   • Longitude distances are scaled by cos(latitude)
%     to approximately account for Earth curvature.
%
%   • Block processing improves memory usage for
%     large interpolation grids.
%
% EXAMPLE
%
%   [loni, lati] = meshgrid(linspace(-120,-100,200), linspace(20,35,200));
%
%   Zi = krigingGeo(lat, lon, Z, lati, loni);
%
%   imagesc(loni(1,:), lati(:,1), Zi)
%   axis xy
%
% SEE ALSO
%   GRIDDATA
%   SCATTEREDINTERPOLANT
%   FITRGP
%
% EGR + IA help

arguments
    lat (:,1) double
    lon (:,1) double
    Z (:,1) double
    lati (:,:) double
    loni (:,:) double
    options.Kernel char = 'squaredexponential'
    options.Standardize (1,1) logical = true
    options.Noise (1,1) double = []
    options.BlockSize (1,1) double {mustBePositive} = 1000
    options.Verbose (1,1) logical = false
end

% toolbox
if ~license('test', 'Statistics_Toolbox')
    error('Statistics and Machine Learning Toolbox is required')
end

% data
valid = ~isnan(lat) & ~isnan(lon) & ~isnan(Z);
lat = lat(valid);
lon = lon(valid);
Z = Z(valid);

% noise
if isempty(options.Noise)
    sigma0 = std(Z) * 0.1;
else
    sigma0 = options.Noise;
end
lat0 = mean(lat, 'omitnan');
x = lon .* cosd(lat0) * 111;
y = lat * 111;
xi = loni .* cosd(lat0) * 111;
yi = lati * 111;

% train GPR model
if options.Verbose
    fprintf('Training Gaussian process model...\n')
end

gprMdl = fitrgp([x, y], Z, 'KernelFunction', options.Kernel, ...
    'Standardize', options.Standardize, 'Sigma', sigma0);

% prediction points
Xpred = [xi(:), yi(:)];
nPred = size(Xpred,1);
nBlocks = ceil(nPred / options.BlockSize);
Zi = zeros(nPred, 1);
VarZ = zeros(nPred, 1);
if options.Verbose
    fprintf('Predicting %d points in %d blocks...\n', nPred, nBlocks)
end

for iBlock = 1:nBlocks
    idx = (iBlock-1)*options.BlockSize + 1 : min(iBlock*options.BlockSize,nPred);
    [Zi(idx), VarZ(idx)] = predict(gprMdl,Xpred(idx,:));
end

% reshape output
Zi = reshape(Zi,size(lati));
VarZ = reshape(VarZ,size(lati));
