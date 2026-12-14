classdef Continuous < urdf.Joint
    %CONTINUOUS Joint that rotates about its axis without position limits (a wheel).
    %   An effort and velocity limit can still be given with 'Limit'.
    %   j = urdf.joints.Continuous(name, parent, child, ...)
    %   Takes the urdf.Joint options ('Origin', 'Axis', ...).

    methods
        function obj = Continuous(name, parentLink, childLink, varargin)
            if nargin < 3
                error('urdf:joints:Continuous:notEnoughInputs', 'Continuous joints need a name, a parent link and a child link.');
            end
            args = urdf.Joint.axisFirst(varargin);
            obj@urdf.Joint(name, 'continuous', parentLink, childLink, args{:});
        end
    end
end
