classdef LinkElement < urdf.URDFTag
    %LINKELEMENT Shared behavior of urdf.Visual and urdf.Collision: an
    %   optional name, an <origin> and a <geometry>.

    methods
        function obj = LinkElement(type, shape, origin, name)
            obj@urdf.URDFTag(type, name);
            if ~isempty(origin)
                obj.setOrigin(origin);
            end
            if ~isempty(shape)
                obj.setGeometry(shape);
            end
        end

        function setOrigin(obj, varargin)
            %SETORIGIN Set from a urdf.Origin, a 1x3 translation, or the six
            %   values (roll, pitch, yaw, x, y, z).
            obj.setSingleChild(urdf.Origin.fromArgs(varargin{:}), true);
        end

        function setOriginObj(obj, origin)
            %SETORIGINOBJ Same as setOrigin(origin). Kept for existing code.
            obj.setOrigin(origin);
        end

        function origin = getOrigin(obj)
            origin = obj.findChild('origin');
        end

        function setGeometry(obj, shapeOrGeometry)
            %SETGEOMETRY Set the geometry from a shape or a urdf.Geometry.
            if isa(shapeOrGeometry, 'urdf.Geometry')
                geometry = shapeOrGeometry;
            else
                geometry = urdf.Geometry(shapeOrGeometry);
            end
            obj.setSingleChild(geometry);
        end

        function geometry = getGeometry(obj)
            geometry = obj.findChild('geometry');
        end

        function shape = getShape(obj)
            %GETSHAPE The geometry's shape, or [] if there is none.
            shape = [];
            geometry = obj.getGeometry();
            if ~isempty(geometry)
                shape = geometry.getShape();
            end
        end

        function addVisualComponent(obj, shape)
            %ADDVISUALCOMPONENT Same as setGeometry. Kept for existing code.
            obj.setGeometry(shape);
        end
    end

    methods (Static, Access = protected)
        function populateFromDOM(obj, node)
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                element = elements{k};
                switch char(element.getNodeName())
                    case 'origin'
                        obj.setOrigin(urdf.Origin.buildFromURDF(element));
                    case 'geometry'
                        obj.setGeometry(urdf.Geometry.buildFromURDF(element));
                    case 'material'
                        obj.setSingleChild(urdf.Material.buildFromURDF(element));
                    otherwise
                        obj.addChild(urdf.URDFTag.fromDOM(element));
                end
            end
        end
    end
end
