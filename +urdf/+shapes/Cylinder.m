classdef Cylinder < urdf.URDFTag
    %CYLINDER Cylinder geometry, centered on its frame, along its z axis.
    %   c = urdf.shapes.Cylinder(radius, length)   % meters

    methods
        function obj = Cylinder(radius, length)
            obj@urdf.URDFTag('cylinder');
            if nargin ~= 2
                error('urdf:shapes:Cylinder:invalidArguments', 'Use urdf.shapes.Cylinder(radius, length).');
            end
            obj.setRadius(radius);
            obj.setLength(length);
        end

        function setRadius(obj, radius)
            obj.setAttribute('radius', urdf.shapes.Cylinder.scalar(radius, 'radius'));
        end

        function setLength(obj, length)
            obj.setAttribute('length', urdf.shapes.Cylinder.scalar(length, 'length'));
        end

        function r = getRadius(obj)
            r = obj.getNumericAttribute('radius');
        end

        function l = getLength(obj)
            l = obj.getNumericAttribute('length');
        end

        function I = inertia(obj, mass)
            %INERTIA Inertia tensor of a solid cylinder of MASS about its center.
            I = urdf.util.inertiaOf(obj, mass);
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.shapes.Cylinder(1, 1);   % placeholder, replaced below
            obj.setAttribute('radius', char(node.getAttribute('radius')));
            obj.setAttribute('length', char(node.getAttribute('length')));
        end
    end

    methods (Static, Access = private)
        function v = scalar(v, label)
            v = urdf.util.parseNumbers(v);
            if numel(v) ~= 1 || v <= 0
                error('urdf:shapes:Cylinder:invalidValue', 'Cylinder %s must be a single positive number.', label);
            end
        end
    end
end
