classdef Sphere < urdf.URDFTag
    %SPHERE Sphere geometry, centered on its frame.
    %   s = urdf.shapes.Sphere(radius)   % meters

    methods
        function obj = Sphere(radius)
            obj@urdf.URDFTag('sphere');
            if nargin ~= 1
                error('urdf:shapes:Sphere:invalidArguments', 'Use urdf.shapes.Sphere(radius).');
            end
            obj.setRadius(radius);
        end

        function setRadius(obj, radius)
            radius = urdf.util.parseNumbers(radius);
            if numel(radius) ~= 1 || radius <= 0
                error('urdf:shapes:Sphere:invalidValue', 'Sphere radius must be a single positive number.');
            end
            obj.setAttribute('radius', radius);
        end

        function r = getRadius(obj)
            r = obj.getNumericAttribute('radius');
        end

        function I = inertia(obj, mass)
            %INERTIA Inertia tensor of a solid sphere of MASS about its center.
            I = urdf.util.inertiaOf(obj, mass);
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.shapes.Sphere(1);   % placeholder, replaced below
            obj.setAttribute('radius', char(node.getAttribute('radius')));
        end
    end
end
