function varargout = rotateCoords(y,x,varargin)
%ROTATECOORDS Rotate 2D or 3D vector components.
%
% SYNTAX
%   [yp,xp]       = rotateCoords(y,x,theta)
%   [y2,x2,z2]    = rotateCoords(y,x,z,heading,pitch,roll)
%
% DESCRIPTION
%   rotateCoords rotates vector components into a rotated coordinate system.
%   The horizontal components follow the ODT coordinate convention (y,x).
%   Inputs may be scalars, vectors, or matrices of equal size.
%
% -------- 2D ROTATION --------
%   [yp,xp] = rotateCoords(y,x,theta)
%
%   Rotates the coordinate axes counterclockwise by THETA degrees.
%   Equivalent to rotating the vector clockwise by THETA.
%
%   xp =  x cos(theta) + y sin(theta)
%   yp = -x sin(theta) + y cos(theta)
%
% -------- 3D ROTATION --------
%   [y2,x2,z2] = rotateCoords(y,x,z,heading,pitch,roll)
%
%   Rotates vector components using Euler angles (degrees).
%
%   ROTATION ORDER (applied in sequence):
%       1) Roll    -> rotation about X axis
%       2) Pitch   -> rotation about Y axis
%       3) Heading -> rotation about Z axis
%
%   NOTES
%   - Horizontal components are supplied and returned as (y,x).
%   - Angles are in degrees.
%   - Positive rotations follow the right-hand rule.
%   - To reverse a rotation, use negative angles.
%
% EXAMPLES
%   % 2D rotation
%   [vRot,uRot] = rotateCoords(v,u,42);
%
%   % 3D rotation
%   [v2,u2,w2] = rotateCoords(v,u,w,heading,pitch,roll);

if nargin == 3
    theta = deg2rad(varargin{1});
    xRot = x.*cos(theta) + y.*sin(theta);
    yRot = -x.*sin(theta) + y.*cos(theta);
    varargout = {yRot,xRot};
else
    z = varargin{1};
    heading = deg2rad(varargin{2});
    pitch = deg2rad(varargin{3});
    roll = deg2rad(varargin{4});
    Rx = [1 0 0; 0 cos(roll) sin(roll); 0 -sin(roll) cos(roll)];
    Ry = [cos(pitch) 0 -sin(pitch); 0 1 0; sin(pitch) 0 cos(pitch)];
    Rz = [cos(heading) sin(heading) 0; -sin(heading) cos(heading) 0; 0 0 1];
    R = Rz*Ry*Rx;
    s = size(x);
    v = R*[x(:) y(:) z(:)]';
    varargout = {reshape(v(2,:),s),reshape(v(1,:),s),reshape(v(3,:),s)};
end
