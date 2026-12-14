classdef Floating < urdf.Joint
    %FLOATING Joint with all 6 degrees of freedom.
    %   j = urdf.joints.Floating(name, parent, child, ...)
    %   Takes the urdf.Joint options ('Origin', 'Axis', ...).

    methods
        function obj = Floating(name, parentLink, childLink, varargin)
            if nargin < 3
                error('urdf:joints:Floating:notEnoughInputs', 'Floating joints need a name, a parent link and a child link.');
            end
            args = urdf.Joint.axisFirst(varargin);
            obj@urdf.Joint(name, 'floating', parentLink, childLink, args{:});
        end
    end
end
