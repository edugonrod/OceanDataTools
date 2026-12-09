function [tend2d, LT, ST, R] = tenddecomp(tensor, P)
% tenddecomp  Descompone un cubo espacio-tiempo (lat x lon x tiempo)
% en tendencia lineal (LT), componente estacional (ST) y residuo (R), y
% calcula la pendiente lineal 2D de la tendencia.
%
% Uso:
%   [tend2d, LT, ST, R] = decomp_tend_estac(tensor, P);
%
% Entradas:
%   tensor - Cubo 3D (nlat x nlon x nt) con la serie temporal.
%   P      - Periodo estacional en muestras (12 mensual, 365.25 diario).
%
% Salidas:
%   tend2d - Matriz (nlat x nlon) con la pendiente lineal de la tendencia.
%   LT     - Cubo 3D (nlat x nlon x nt) tendencia a largo plazo.
%   ST     - Cubo 3D (nlat x nlon x nt) componente estacional.
%   R      - Cubo 3D (nlat x nlon x nt) residuo.

if nargin < 2
    error('Se requiere el periodo P (p.ej. 12 para mensual).');
end

% 1. Remodelar cubo a matriz 2D: (tiempo x total_pixeles)
[nlat, nlon, nt] = size(tensor);
Y = reshape(permute(tensor, [3, 1, 2]), nt, []);

% 2. Matriz de diseño
t = (1:nt)';
X_trend = [ones(nt, 1), t];
X_seas  = [cos(2*pi*t/P), sin(2*pi*t/P), cos(4*pi*t/P), sin(4*pi*t/P)];
X = [X_trend, X_seas];

% 3. Mínimos cuadrados vectorizado sobre píxeles válidos (sin NaN)
validos = ~any(isnan(Y), 1);
B = zeros(size(X, 2), size(Y, 2));
if any(validos)
    B(:, validos) = X \ Y(:, validos);
end

% 4. Reconstruir componentes
LT_2d = X_trend * B(1:2,     :);   % Tendencia a largo plazo
ST_2d = X_seas  * B(3:end,   :);   % Componente estacional
R_2d  = Y - (LT_2d + ST_2d);       % Residuo

% Asignar NaN a píxeles inválidos
LT_2d(:, ~validos) = NaN;
ST_2d(:, ~validos) = NaN;
R_2d (:, ~validos) = NaN;

% 5. Regresar todo a cubos 3D originales (lat x lon x tiempo)
LT = ipermute(reshape(LT_2d, nt, nlat, nlon), [3, 1, 2]);
ST = ipermute(reshape(ST_2d, nt, nlat, nlon), [3, 1, 2]);
R  = ipermute(reshape(R_2d,  nt, nlat, nlon), [3, 1, 2]);

% 6. Matriz 2D de pendientes a partir de LT (nlat x nlon)
t_centrado  = reshape(t - mean(t), 1, 1, nt);          % <-- 1x1xnt para broadcasting
LT_centrada = LT - mean(LT, 3, 'omitnan');             % nlat x nlon x nt
tend2d = sum(LT_centrada .* t_centrado, 3, 'omitnan') ./ sum(t_centrado.^2);
tend2d(all(isnan(LT), 3)) = NaN;

end
