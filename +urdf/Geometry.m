classdef Geometry < urdf.URDFTag
    %GEOMETRY The <geometry> of a visual or collision element. Holds one
    %   shape: urdf.shapes.Box, Cylinder, Sphere or Mesh.

    methods
        function obj = Geometry(shape)
            obj@urdf.URDFTag('geometry');
            if nargin >= 1 && ~isempty(shape)
                obj.setShape(shape);
            end
        end

        function setShape(obj, shape)
            if ~isa(shape, 'urdf.URDFTag') || ~any(strcmp(shape.type, {'box', 'cylinder', 'sphere', 'mesh'}))
                error('urdf:Geometry:invalidShape', ...
                    'Geometry needs a urdf.shapes.Box, Cylinder, Sphere or Mesh.');
            end
            obj.clearChildren();
            obj.addChild(shape);
        end

        function shape = getShape(obj)
            %GETSHAPE The shape, or [] if none has been set.
            shape = [];
            if ~isempty(obj.children)
                shape = obj.children{1};
            end
        end

        function addVisualComponent(obj, shape)
            %ADDVISUALCOMPONENT Same as setShape. Kept for existing code.
            obj.setShape(shape);
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.Geometry();
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                element = elements{k};
                switch char(element.getNodeName())
                    case 'box'
                        shape = urdf.shapes.Box.buildFromURDF(element);
                    case 'cylinder'
                        shape = urdf.shapes.Cylinder.buildFromURDF(element);
                    case 'sphere'
                        shape = urdf.shapes.Sphere.buildFromURDF(element);
                    case 'mesh'
                        shape = urdf.shapes.Mesh.buildFromURDF(element);
                    otherwise
                        shape = urdf.URDFTag.fromDOM(element);
                end
                % Keep everything that was in the file; the validator
                % reports a geometry with more than one shape.
                shape.parent = obj;
                obj.children{end + 1} = shape;
            end
        end
    end
end
