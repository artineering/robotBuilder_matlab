classdef Planar < urdf.Joint
    %PLANAR Joint that moves in the plane perpendicular to its axis.
    %   j = urdf.joints.Planar(name, parent, child, ...)
    %   Takes the urdf.Joint options ('Origin', 'Axis', ...).

    methods
        function obj = Planar(name, parentLink, childLink, varargin)
            if nargin < 3
                error('urdf:joints:Planar:notEnoughInputs', 'Planar joints need a name, a parent link and a child link.');
            end
            args = urdf.Joint.axisFirst(varargin);
            obj@urdf.Joint(name, 'planar', parentLink, childLink, args{:});
        end
    end
end
