classdef Link < urdf.URDFTag
    %LINK A rigid body of the robot: its mass properties (inertial), what
    %   it looks like (one or more visuals) and its contact shape (one or
    %   more collisions).
    %
    %   Example:
    %       link = urdf.Link('base_link');
    %       body = urdf.shapes.Box([0.4 0.3 0.1]);
    %       link.addVisual(body, 'Material', 'grey');
    %       link.addCollision(body);
    %       link.setInertialFromShape(4.0, body);   % 4 kg solid box

    methods
        function obj = Link(name)
            if nargin < 1 || isempty(name)
                error('urdf:Link:missingName', 'A link needs a name.');
            end
            obj@urdf.URDFTag('link', name);
        end

        %% Inertial
        function inertial = setInertial(obj, massOrInertial, inertia, origin)
            %SETINERTIAL Set the link's mass properties.
            %   link.setInertial(mass, I)          % 3x3 tensor about the COM
            %   link.setInertial(mass, I, origin)  % COM origin: urdf.Origin or [x y z]
            %   link.setInertial(inertialObject)
            if isa(massOrInertial, 'urdf.Inertial')
                inertial = massOrInertial;
            else
                if nargin < 3
                    error('urdf:Link:missingInertia', 'Give both the mass and the 3x3 inertia tensor.');
                end
                if nargin < 4
                    origin = [];
                end
                inertial = urdf.Inertial(massOrInertial, inertia, origin);
            end
            obj.setSingleChild(inertial, true);
        end

        function inertial = setInertialFromShape(obj, mass, shape, origin)
            %SETINERTIALFROMSHAPE Mass properties of a solid box, cylinder
            %   or sphere of uniform density. ORIGIN places the shape's
            %   center in the link frame (default: the link origin); use the
            %   same origin as the shape's visual.
            if nargin < 4
                origin = [];
            end
            inertial = obj.setInertial(mass, urdf.util.inertiaOf(shape, mass), origin);
        end

        function inertial = getInertial(obj)
            inertial = obj.findChild('inertial');
        end

        %% Visuals and collisions
        function visual = addVisual(obj, shapeOrVisual, varargin)
            %ADDVISUAL Add a visual. Takes a shape plus the urdf.Visual
            %   options ('Origin', 'Material', 'Name'), or a urdf.Visual.
            if isa(shapeOrVisual, 'urdf.Visual')
                visual = shapeOrVisual;
            else
                visual = urdf.Visual(shapeOrVisual, varargin{:});
            end
            obj.addChild(visual);
        end

        function collision = addCollision(obj, shapeOrCollision, varargin)
            %ADDCOLLISION Add a collision shape. Takes a shape plus the
            %   urdf.Collision options ('Origin', 'Name'), or a urdf.Collision.
            if isa(shapeOrCollision, 'urdf.Collision')
                collision = shapeOrCollision;
            else
                collision = urdf.Collision(shapeOrCollision, varargin{:});
            end
            obj.addChild(collision);
        end

        function visuals = getVisuals(obj)
            visuals = obj.findChildren('visual');
        end

        function collisions = getCollisions(obj)
            collisions = obj.findChildren('collision');
        end

        function visual = getVisual(obj, index)
            %GETVISUAL The INDEX-th visual (default 1), or [] if missing.
            if nargin < 2
                index = 1;
            end
            visuals = obj.getVisuals();
            visual = [];
            if index <= numel(visuals)
                visual = visuals{index};
            end
        end

        function collision = getCollision(obj, index)
            if nargin < 2
                index = 1;
            end
            collisions = obj.getCollisions();
            collision = [];
            if index <= numel(collisions)
                collision = collisions{index};
            end
        end

        function setOrigin(obj, varargin)
            %SETORIGIN Set the origin of every visual and collision of the
            %   link. Takes a urdf.Origin, [x y z], or (roll, pitch, yaw, x, y, z).
            origin = urdf.Origin.fromArgs(varargin{:});
            elements = [obj.getVisuals(), obj.getCollisions()];
            for k = 1:numel(elements)
                % Each element gets its own copy of the origin.
                elements{k}.setOrigin(urdf.Origin.at(origin.getXYZ(), origin.getRPY()));
            end
        end

        function addVisualComponent(obj, shape)
            %ADDVISUALCOMPONENT Set the shape of the first visual, adding a
            %   visual if the link has none. Kept for existing code.
            visual = obj.getVisual(1);
            if isempty(visual)
                obj.addVisual(shape);
            else
                visual.setGeometry(shape);
            end
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.Link(char(node.getAttribute('name')));
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                element = elements{k};
                switch char(element.getNodeName())
                    case 'inertial'
                        obj.setInertial(urdf.Inertial.buildFromURDF(element));
                    case 'visual'
                        obj.addVisual(urdf.Visual.buildFromURDF(element));
                    case 'collision'
                        obj.addCollision(urdf.Collision.buildFromURDF(element));
                    otherwise
                        obj.addChild(urdf.URDFTag.fromDOM(element));
                end
            end
        end
    end
end
