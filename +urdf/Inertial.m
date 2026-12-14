classdef Inertial < urdf.URDFTag
    %INERTIAL Mass properties of a link: mass, inertia tensor and the
    %   origin of the center of mass in the link frame.
    %
    %   in = urdf.Inertial(mass, I)            % I is a 3x3 symmetric tensor
    %   in = urdf.Inertial(mass, I, origin)    % origin: urdf.Origin or [x y z]
    %
    %   The tensor is about the center of mass, in kg*m^2. The helpers
    %   urdf.shapes.Box/Cylinder/Sphere.inertia(mass) and
    %   urdf.Link.setInertialFromShape compute it for solid primitives.

    methods
        function obj = Inertial(mass, inertia, origin)
            obj@urdf.URDFTag('inertial');
            if nargin >= 3 && ~isempty(origin)
                obj.setOrigin(origin);
            end
            if nargin >= 1
                obj.setMass(mass);
            end
            if nargin >= 2
                obj.setInertia(inertia);
            end
        end

        function setOrigin(obj, varargin)
            obj.setSingleChild(urdf.Origin.fromArgs(varargin{:}), true);
        end

        function origin = getOrigin(obj)
            origin = obj.findChild('origin');
        end

        function setMass(obj, mass)
            mass = urdf.util.parseNumbers(mass);
            if numel(mass) ~= 1 || mass < 0
                error('urdf:Inertial:invalidMass', 'Mass must be a single number of at least 0.');
            end
            massTag = urdf.URDFTag('mass');
            massTag.setAttribute('value', mass);
            obj.setSingleChild(massTag);
        end

        function mass = getMass(obj)
            mass = [];
            massTag = obj.findChild('mass');
            if ~isempty(massTag)
                mass = massTag.getNumericAttribute('value');
            end
        end

        function setInertia(obj, inertia)
            %SETINERTIA Set the tensor from a 3x3 matrix or a struct with
            %   fields ixx, ixy, ixz, iyy, iyz, izz.
            if isstruct(inertia)
                I = [inertia.ixx inertia.ixy inertia.ixz;
                     inertia.ixy inertia.iyy inertia.iyz;
                     inertia.ixz inertia.iyz inertia.izz];
            else
                I = inertia;
            end
            if ~isnumeric(I) || ~isequal(size(I), [3 3])
                error('urdf:Inertial:invalidInertia', 'Inertia must be a 3x3 matrix or a struct with fields ixx, ixy, ixz, iyy, iyz, izz.');
            end
            if max(max(abs(I - I'))) > 1e-12 * max(1, max(abs(I(:))))
                error('urdf:Inertial:asymmetricInertia', 'The inertia tensor must be symmetric.');
            end
            tag = urdf.URDFTag('inertia');
            tag.setAttribute('ixx', I(1, 1));
            tag.setAttribute('ixy', I(1, 2));
            tag.setAttribute('ixz', I(1, 3));
            tag.setAttribute('iyy', I(2, 2));
            tag.setAttribute('iyz', I(2, 3));
            tag.setAttribute('izz', I(3, 3));
            obj.setSingleChild(tag);
        end

        function I = getInertia(obj)
            %GETINERTIA The 3x3 tensor, or [] when there is no <inertia>.
            I = [];
            tag = obj.findChild('inertia');
            if isempty(tag)
                return;
            end
            v = @(n) tag.getNumericAttribute(n, 0);
            I = [v('ixx') v('ixy') v('ixz'); v('ixy') v('iyy') v('iyz'); v('ixz') v('iyz') v('izz')];
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.Inertial();
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                element = elements{k};
                if strcmp(char(element.getNodeName()), 'origin')
                    obj.setOrigin(urdf.Origin.buildFromURDF(element));
                else
                    obj.setSingleChild(urdf.URDFTag.fromDOM(element));
                end
            end
        end
    end
end
