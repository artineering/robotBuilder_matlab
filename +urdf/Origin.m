classdef Origin < urdf.URDFTag
    %ORIGIN The <origin> of a joint, inertial, visual or collision element.
    %   An origin is a translation xyz (meters) and a rotation rpy (radians,
    %   roll about x, then pitch about y, then yaw about z, all about fixed
    %   axes, as URDF defines it).
    %
    %   o = urdf.Origin.at([x y z])           % translation only
    %   o = urdf.Origin.at([x y z], [r p y])  % translation and rotation
    %   o = urdf.Origin(roll, pitch, yaw, x, y, z)  % original argument order
    %
    %   Wherever an option or method takes an origin, it accepts a
    %   urdf.Origin or a 1x3 translation [x y z].

    methods
        function obj = Origin(roll, pitch, yaw, x, y, z)
            obj@urdf.URDFTag('origin');
            obj.setAttribute('xyz', [0 0 0]);
            obj.setAttribute('rpy', [0 0 0]);
            if nargin == 6
                obj.reset(roll, pitch, yaw, x, y, z);
            elseif nargin ~= 0
                error('urdf:Origin:invalidArguments', ...
                    'Use urdf.Origin(), urdf.Origin(roll, pitch, yaw, x, y, z) or urdf.Origin.at(xyz, rpy).');
            end
        end

        function reset(obj, roll, pitch, yaw, x, y, z)
            obj.setXYZ([urdf.Origin.toNumber(x), urdf.Origin.toNumber(y), urdf.Origin.toNumber(z)]);
            obj.setRPY([urdf.Origin.toNumber(roll), urdf.Origin.toNumber(pitch), urdf.Origin.toNumber(yaw)]);
        end

        function setXYZ(obj, xyz)
            obj.setAttribute('xyz', urdf.Origin.checkTriple(xyz, 'xyz'));
        end

        function setRPY(obj, rpy)
            obj.setAttribute('rpy', urdf.Origin.checkTriple(rpy, 'rpy'));
        end

        function xyz = getXYZ(obj)
            xyz = obj.getNumericAttribute('xyz', [0 0 0]);
        end

        function rpy = getRPY(obj)
            rpy = obj.getNumericAttribute('rpy', [0 0 0]);
        end

        function T = getTransform(obj)
            %GETTRANSFORM 4x4 homogeneous transform of this origin.
            rpy = obj.getRPY();
            cr = cos(rpy(1)); sr = sin(rpy(1));
            cp = cos(rpy(2)); sp = sin(rpy(2));
            cy = cos(rpy(3)); sy = sin(rpy(3));
            Rx = [1 0 0; 0 cr -sr; 0 sr cr];
            Ry = [cp 0 sp; 0 1 0; -sp 0 cp];
            Rz = [cy -sy 0; sy cy 0; 0 0 1];
            T = eye(4);
            T(1:3, 1:3) = Rz * Ry * Rx;
            T(1:3, 4) = obj.getXYZ()';
        end

        % Single-value setters kept for existing code.
        function setX(obj, v), obj.setComponent('xyz', 1, v); end
        function setY(obj, v), obj.setComponent('xyz', 2, v); end
        function setZ(obj, v), obj.setComponent('xyz', 3, v); end
        function setRoll(obj, v), obj.setComponent('rpy', 1, v); end
        function setPitch(obj, v), obj.setComponent('rpy', 2, v); end
        function setYaw(obj, v), obj.setComponent('rpy', 3, v); end
    end

    methods (Access = private)
        function setComponent(obj, attrName, index, value)
            values = obj.getNumericAttribute(attrName, [0 0 0]);
            values(index) = urdf.Origin.toNumber(value);
            obj.setAttribute(attrName, values);
        end
    end

    methods (Static)
        function obj = at(xyz, rpy)
            %AT Origin from a translation [x y z] and optional rotation [r p y].
            if nargin < 2
                rpy = [0 0 0];
            end
            obj = urdf.Origin();
            obj.setXYZ(xyz);
            obj.setRPY(rpy);
        end

        function obj = from(value)
            %FROM Convert a urdf.Origin or a 1x3 translation to a urdf.Origin.
            if isa(value, 'urdf.Origin')
                obj = value;
            elseif isnumeric(value) && numel(value) == 3
                obj = urdf.Origin.at(value);
            else
                error('urdf:Origin:invalidOrigin', ...
                    'An origin must be a urdf.Origin or a 1x3 translation [x y z]. Use urdf.Origin.at(xyz, rpy) to add a rotation.');
            end
        end

        function obj = fromArgs(varargin)
            %FROMARGS Origin from either one urdf.Origin/translation argument
            %   or the six arguments (roll, pitch, yaw, x, y, z).
            if numel(varargin) == 6
                obj = urdf.Origin(varargin{:});
            elseif numel(varargin) == 1
                obj = urdf.Origin.from(varargin{1});
            else
                error('urdf:Origin:invalidOrigin', ...
                    'Give a urdf.Origin, a 1x3 translation, or (roll, pitch, yaw, x, y, z).');
            end
        end

        function obj = buildFromURDF(node)
            obj = urdf.Origin();
            xyz = char(node.getAttribute('xyz'));
            rpy = char(node.getAttribute('rpy'));
            if ~isempty(xyz)
                obj.setXYZ(urdf.util.parseNumbers(xyz));
            end
            if ~isempty(rpy)
                obj.setRPY(urdf.util.parseNumbers(rpy));
            end
        end
    end

    methods (Static, Access = private)
        function v = toNumber(v)
            if ~isnumeric(v)
                v = urdf.util.parseNumbers(v);
            end
        end

        function v = checkTriple(v, label)
            v = urdf.util.parseNumbers(v);
            if numel(v) ~= 3
                error('urdf:Origin:invalidTriple', '%s must have exactly 3 values.', label);
            end
        end
    end
end
