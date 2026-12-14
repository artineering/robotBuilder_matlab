classdef Fixed < urdf.Joint
    %FIXED Rigid connection: the child link does not move relative to the parent.
    %   j = urdf.joints.Fixed(name, parent, child, ...)
    %   Takes the urdf.Joint options ('Origin', 'Axis', ...).

    methods
        function obj = Fixed(name, parentLink, childLink, varargin)
            if nargin < 3
                error('urdf:joints:Fixed:notEnoughInputs', 'Fixed joints need a name, a parent link and a child link.');
            end
            args = urdf.Joint.axisFirst(varargin);
            obj@urdf.Joint(name, 'fixed', parentLink, childLink, args{:});
        end
    end
end
