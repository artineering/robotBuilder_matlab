classdef Prismatic < urdf.Joint
    %PRISMATIC Sliding joint that moves along its axis between limits.
    %   j = urdf.joints.Prismatic(name, parent, child, lower, upper, effort, velocity, ...)
    %   lower and upper are in meters, effort in N, velocity in m/s.
    %   Takes the urdf.Joint options ('Origin', 'Axis', 'Dynamics', ...).

    methods
        function obj = Prismatic(name, parentLink, childLink, lower, upper, effort, velocity, varargin)
            if nargin < 7
                error('urdf:joints:Prismatic:notEnoughInputs', ...
                    'Prismatic joints need name, parent, child, lower, upper, effort and velocity.');
            end
            args = urdf.Joint.axisFirst(varargin);
            obj@urdf.Joint(name, 'prismatic', parentLink, childLink, args{:});
            obj.setLimit(struct('lower', lower, 'upper', upper, 'effort', effort, 'velocity', velocity));
        end
    end
end
