classdef Box < urdf.URDFTag
    %BOX Box geometry, centered on its frame. Size is [x y z] in meters.
    %   b = urdf.shapes.Box([0.4 0.3 0.1]) or urdf.shapes.Box(0.4, 0.3, 0.1)

    methods
        function obj = Box(x, y, z)
            obj@urdf.URDFTag('box');
            if nargin == 1
                obj.setSize(x);
            elseif nargin == 3
                obj.setSize([urdf.util.parseNumbers(x), urdf.util.parseNumbers(y), urdf.util.parseNumbers(z)]);
            else
                error('urdf:shapes:Box:invalidArguments', 'Use urdf.shapes.Box([x y z]) or urdf.shapes.Box(x, y, z).');
            end
        end

        function setSize(obj, sz)
            sz = urdf.util.parseNumbers(sz);
            if numel(sz) ~= 3 || any(sz <= 0)
                error('urdf:shapes:Box:invalidSize', 'Box size must be 3 positive values.');
            end
            obj.setAttribute('size', sz);
        end

        function sz = getSize(obj)
            sz = obj.getNumericAttribute('size');
        end

        function I = inertia(obj, mass)
            %INERTIA Inertia tensor of a solid box of MASS about its center.
            I = urdf.util.inertiaOf(obj, mass);
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.shapes.Box([1 1 1]);   % placeholder, replaced below
            obj.setAttribute('size', char(node.getAttribute('size')));
        end
    end
end
