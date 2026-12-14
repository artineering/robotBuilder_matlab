classdef Joint < urdf.URDFTag
    %JOINT A joint connecting a parent link to a child link.
    %   Usually created through a subclass in urdf.joints (Revolute,
    %   Continuous, Prismatic, Fixed, Floating, Planar), which all accept
    %   these name-value options:
    %
    %   'Origin'           child frame relative to the parent link:
    %                      urdf.Origin or [x y z]
    %   'Axis'             [x y z] joint axis (URDF default [1 0 0])
    %   'Limit'            struct with lower, upper, effort, velocity, or
    %                      [lower upper effort velocity]
    %   'Dynamics'         struct with damping, friction, or [damping friction]
    %   'SafetyController' struct with soft_lower_limit, soft_upper_limit,
    %                      k_position, k_velocity, or those 4 values in order
    %   'Calibration'      struct with rising and/or falling
    %   'Mimic'            joint name, or struct with joint, multiplier, offset
    %
    %   Units: meters, radians, N or N*m for effort, m/s or rad/s for velocity.
    %
    %   Example:
    %       j = urdf.joints.Revolute('pan_joint', 'mast', 'pan_link', ...
    %               -pi/2, pi/2, 1.5, 2.0, ...
    %               'Origin', [0 0 0.11], 'Axis', [0 0 1], ...
    %               'Dynamics', struct('damping', 0.05, 'friction', 0));

    methods
        function obj = Joint(name, jointType, parentName, childName, varargin)
            if nargin < 4
                error('urdf:Joint:notEnoughInputs', 'A joint needs a name, a type, a parent link and a child link.');
            end
            if isempty(name)
                error('urdf:Joint:missingName', 'A joint needs a name.');
            end
            obj@urdf.URDFTag('joint', name);
            jointType = lower(urdf.util.toText(jointType));
            if ~any(strcmp(jointType, urdf.Joint.validTypes()))
                error('urdf:Joint:invalidType', 'Unknown joint type ''%s''. Valid types are: %s.', ...
                    jointType, strjoin(urdf.Joint.validTypes(), ', '));
            end
            obj.setAttribute('type', jointType);
            opts = urdf.util.parseOptions(urdf.Joint.defaultOptions(), varargin, class(obj));

            if ~isempty(opts.Origin)
                obj.setOrigin(opts.Origin);
            end
            parentTag = urdf.URDFTag('parent');
            parentTag.setAttribute('link', parentName);
            obj.addChild(parentTag);
            childTag = urdf.URDFTag('child');
            childTag.setAttribute('link', childName);
            obj.addChild(childTag);

            if ~isempty(opts.Axis)
                obj.setAxis(opts.Axis);
            end
            if ~isempty(opts.Calibration)
                obj.setTagValues('calibration', opts.Calibration, {'rising', 'falling'});
            end
            if ~isempty(opts.Dynamics)
                obj.setTagValues('dynamics', opts.Dynamics, {'damping', 'friction'});
            end
            if ~isempty(opts.Limit)
                obj.setLimit(opts.Limit);
            end
            if ~isempty(opts.SafetyController)
                obj.setTagValues('safety_controller', opts.SafetyController, ...
                    {'soft_lower_limit', 'soft_upper_limit', 'k_position', 'k_velocity'});
            end
            if ~isempty(opts.Mimic)
                if isstruct(opts.Mimic)
                    obj.setTagValues('mimic', opts.Mimic, {'joint', 'multiplier', 'offset'});
                else
                    obj.setMimic(opts.Mimic);
                end
            end
        end

        %% Type and links
        function t = getType(obj)
            t = obj.getAttribute('type');
        end

        function name = getParentLink(obj)
            name = obj.findChild('parent').getAttribute('link', '');
        end

        function name = getChildLink(obj)
            name = obj.findChild('child').getAttribute('link', '');
        end

        function setParentLink(obj, parentName)
            obj.findChild('parent').setAttribute('link', parentName);
        end

        function setChildLink(obj, childName)
            obj.findChild('child').setAttribute('link', childName);
        end

        function updateParentLink(obj, parentName)
            obj.setParentLink(parentName);
        end

        function updateChildLink(obj, childName)
            obj.setChildLink(childName);
        end

        %% Origin and axis
        function setOrigin(obj, varargin)
            %SETORIGIN Set from a urdf.Origin, [x y z], or (roll, pitch, yaw, x, y, z).
            obj.setSingleChild(urdf.Origin.fromArgs(varargin{:}), true);
        end

        function setOriginObj(obj, origin)
            obj.setOrigin(origin);
        end

        function origin = getOrigin(obj)
            %GETORIGIN The <origin>, or [] (the parent link frame) if unset.
            origin = obj.findChild('origin');
        end

        function setAxis(obj, xyz)
            if isa(xyz, 'urdf.Axis')
                axisTag = xyz;
            else
                axisTag = urdf.Axis(xyz);
            end
            obj.setSingleChild(axisTag);
        end

        function xyz = getAxis(obj)
            %GETAXIS The axis, or URDF's default [1 0 0] when unset.
            axisTag = obj.findChild('axis');
            if isempty(axisTag)
                xyz = [1 0 0];
            else
                xyz = axisTag.getXYZ();
            end
        end

        %% Limits and dynamics
        function setLimit(obj, varargin)
            %SETLIMIT Set any of the limit values. Takes a struct, a vector
            %   [lower upper effort velocity], or name-value pairs:
            %   joint.setLimit('lower', -1, 'upper', 1)
            if numel(varargin) == 1
                values = varargin{1};
            else
                values = struct(varargin{:});
            end
            obj.setTagValues('limit', values, {'lower', 'upper', 'effort', 'velocity'});
        end

        function limit = getLimit(obj)
            %GETLIMIT Struct with lower, upper, effort, velocity ([] if unset).
            limit = obj.getTagValues('limit', {'lower', 'upper', 'effort', 'velocity'});
        end

        function setLimits(obj, lowerLimit, upperLimit)
            obj.setLimit(struct('lower', lowerLimit, 'upper', upperLimit));
        end

        function setEffort(obj, effort)
            obj.setLimit(struct('effort', effort));
        end

        function setVelocity(obj, velocity)
            obj.setLimit(struct('velocity', velocity));
        end

        function setDynamics(obj, damping, friction)
            %SETDYNAMICS Viscous damping (N*s/m or N*m*s/rad) and static
            %   friction (N or N*m). Either may be [] to leave it out.
            if nargin < 3
                friction = [];
            end
            obj.setTagValues('dynamics', struct('damping', damping, 'friction', friction), {'damping', 'friction'});
        end

        function dynamics = getDynamics(obj)
            dynamics = obj.getTagValues('dynamics', {'damping', 'friction'});
        end

        function setSafetyController(obj, softLower, softUpper, kPosition, kVelocity)
            %SETSAFETYCONTROLLER Soft limits and gains used by ROS
            %   controllers to slow a joint before its hard limits.
            obj.setTagValues('safety_controller', ...
                struct('soft_lower_limit', softLower, 'soft_upper_limit', softUpper, ...
                       'k_position', kPosition, 'k_velocity', kVelocity), ...
                {'soft_lower_limit', 'soft_upper_limit', 'k_position', 'k_velocity'});
        end

        function values = getSafetyController(obj)
            values = obj.getTagValues('safety_controller', ...
                {'soft_lower_limit', 'soft_upper_limit', 'k_position', 'k_velocity'});
        end

        function setCalibration(obj, rising, falling)
            if nargin < 3
                falling = [];
            end
            obj.setTagValues('calibration', struct('rising', rising, 'falling', falling), {'rising', 'falling'});
        end

        function setMimic(obj, jointName, multiplier, offset)
            %SETMIMIC Make this joint follow another:
            %   value = multiplier * other + offset (defaults 1 and 0).
            if nargin < 3
                multiplier = 1;
            end
            if nargin < 4
                offset = 0;
            end
            mimic = urdf.URDFTag('mimic');
            mimic.setAttribute('joint', jointName);
            mimic.setAttribute('multiplier', multiplier);
            mimic.setAttribute('offset', offset);
            obj.setSingleChild(mimic);
        end

        function values = getMimic(obj)
            values = obj.getTagValues('mimic', {'multiplier', 'offset'});
            mimic = obj.findChild('mimic');
            if isempty(mimic)
                values.joint = '';
            else
                values.joint = mimic.getAttribute('joint', '');
            end
        end
    end

    methods (Access = protected)
        function tag = setTagValues(obj, tagType, values, fieldOrder)
            %SETTAGVALUES Set attributes of the child TAGTYPE (adding it if
            %   needed) from a struct or a numeric vector in FIELDORDER.
            %   Empty struct fields are left unchanged.
            if isnumeric(values)
                if numel(values) > numel(fieldOrder)
                    error('urdf:Joint:tooManyValues', '<%s> takes at most %d values: %s.', ...
                        tagType, numel(fieldOrder), strjoin(fieldOrder, ', '));
                end
                s = struct();
                for k = 1:numel(values)
                    s.(fieldOrder{k}) = values(k);
                end
                values = s;
            end
            if ~isstruct(values)
                error('urdf:Joint:invalidValues', '<%s> values must be a struct or a numeric vector.', tagType);
            end
            names = fieldnames(values);
            unknown = setdiff(names, fieldOrder);
            if ~isempty(unknown)
                error('urdf:Joint:unknownField', '<%s> has no attribute ''%s''. Valid ones are: %s.', ...
                    tagType, unknown{1}, strjoin(fieldOrder, ', '));
            end
            tag = obj.getOrAddChild(tagType);
            for k = 1:numel(names)
                value = values.(names{k});
                if ~isempty(value)
                    tag.setAttribute(names{k}, value);
                end
            end
        end

        function values = getTagValues(obj, tagType, fieldOrder)
            values = struct();
            tag = obj.findChild(tagType);
            for k = 1:numel(fieldOrder)
                if isempty(tag)
                    values.(fieldOrder{k}) = [];
                else
                    values.(fieldOrder{k}) = tag.getNumericAttribute(fieldOrder{k});
                end
            end
        end
    end

    methods (Static)
        function types = validTypes()
            types = {'revolute', 'continuous', 'prismatic', 'fixed', 'floating', 'planar'};
        end

        function opts = defaultOptions()
            opts = struct('Origin', [], 'Axis', [], 'Limit', [], 'Dynamics', [], ...
                'SafetyController', [], 'Calibration', [], 'Mimic', []);
        end

        function args = axisFirst(args)
            %AXISFIRST Accept an axis vector as the first optional argument
            %   (the original Revolute signature) by naming it 'Axis'.
            if ~isempty(args) && isnumeric(args{1})
                args = [{'Axis'}, args];
            end
        end

        function obj = buildFromURDF(node)
            name = char(node.getAttribute('name'));
            jointType = char(node.getAttribute('type'));
            parentName = '';
            childName = '';
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                switch char(elements{k}.getNodeName())
                    case 'parent'
                        parentName = char(elements{k}.getAttribute('link'));
                    case 'child'
                        childName = char(elements{k}.getAttribute('link'));
                end
            end

            switch jointType
                case 'revolute'
                    obj = urdf.joints.Revolute(name, parentName, childName, 0, 0, 0, 0);
                    obj.removeChild('limit');  % replaced by the file's own <limit>, if any
                case 'prismatic'
                    obj = urdf.joints.Prismatic(name, parentName, childName, 0, 0, 0, 0);
                    obj.removeChild('limit');
                case 'continuous'
                    obj = urdf.joints.Continuous(name, parentName, childName);
                case 'fixed'
                    obj = urdf.joints.Fixed(name, parentName, childName);
                case 'floating'
                    obj = urdf.joints.Floating(name, parentName, childName);
                case 'planar'
                    obj = urdf.joints.Planar(name, parentName, childName);
                otherwise
                    error('urdf:Joint:invalidType', 'Joint ''%s'' has unknown type ''%s''.', name, jointType);
            end

            for k = 1:numel(elements)
                element = elements{k};
                switch char(element.getNodeName())
                    case {'parent', 'child'}
                        % already set
                    case 'origin'
                        obj.setOrigin(urdf.Origin.buildFromURDF(element));
                    case 'axis'
                        obj.setSingleChild(urdf.Axis.buildFromURDF(element));
                    otherwise
                        obj.addChild(urdf.URDFTag.fromDOM(element));
                end
            end
        end
    end
end
