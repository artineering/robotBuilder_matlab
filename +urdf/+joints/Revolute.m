classdef Revolute < urdf.Joint
    %REVOLUTE Hinge joint that rotates about its axis between limits.
    %   j = urdf.joints.Revolute(name, parent, child, lower, upper, effort, velocity, ...)
    %   lower and upper are in radians, effort in N*m, velocity in rad/s.
    %   Takes the urdf.Joint options ('Origin', 'Axis', 'Dynamics', ...).
    %   An axis vector may also be given right after velocity.

    methods
        function obj = Revolute(name, parentLink, childLink, lower, upper, effort, velocity, varargin)
            if nargin < 7
                error('urdf:joints:Revolute:notEnoughInputs', ...
                    'Revolute joints need name, parent, child, lower, upper, effort and velocity.');
            end
            args = urdf.Joint.axisFirst(varargin);
            obj@urdf.Joint(name, 'revolute', parentLink, childLink, args{:});
            obj.setLimit(struct('lower', lower, 'upper', upper, 'effort', effort, 'velocity', velocity));
        end
    end
end
