classdef Component < handle
    %COMPONENT A reusable group of links and joints with named parameters.
    %   Build the component once, then add as many instances to a robot as
    %   you need, each with its own parameter values and name prefix.
    %
    %   Example:
    %       wheel = urdf.Component('wheel');
    %       wheel.addLink(urdf.Link('mount'));
    %       tyre = urdf.Link('tyre');
    %       tyre.addVisual(urdf.shapes.Cylinder(0.05, 0.02));
    %       wheel.addLink(tyre);
    %       wheel.addJoint(urdf.joints.Continuous('axle', 'mount', 'tyre', 'Axis', [0 0 1]));
    %       wheel.addParameter('radius', 0.05, 'tyre.visual.geometry.cylinder.radius');
    %
    %       robot = wheel.createInstance(robot, 'left', struct('radius', 0.06), ...
    %           'AttachTo', 'base_link', 'Origin', urdf.Origin.at([0 0.2 0], [-pi/2 0 0]));
    %
    %   The instance's links and joints are renamed left_mount, left_tyre,
    %   left_axle. With 'AttachTo', a fixed joint left_attach_joint connects
    %   the given robot link to the component's attach point (its root link
    %   unless setAttachPoint names another).

    properties
        shadowRobot    % urdf.Robot holding the component definition
        parameters     % containers.Map: name -> struct(defaultValue, appliesTo)
        attachPoint    % link of the component that instances attach by
    end

    methods
        function obj = Component(name)
            obj.shadowRobot = urdf.Robot(name);
            obj.parameters = containers.Map('KeyType', 'char', 'ValueType', 'any');
            obj.attachPoint = '';
        end

        function link = addLink(obj, link)
            link = obj.shadowRobot.addLink(link);
        end

        function joint = addJoint(obj, joint)
            joint = obj.shadowRobot.addJoint(joint);
        end

        function material = addMaterial(obj, material, varargin)
            material = obj.shadowRobot.addMaterial(material, varargin{:});
        end

        function addParameter(obj, name, defaultValue, appliesTo)
            %ADDPARAMETER Define a parameter. APPLIESTO is a dotted path
            %   from a link or joint name to an attribute, for example
            %   'tyre.visual.geometry.cylinder.radius' or 'axle.limit.effort'.
            name = urdf.util.toText(name);
            if isKey(obj.parameters, name)
                error('urdf:Component:duplicateParameter', 'Parameter %s already exists.', name);
            end
            obj.parameters(name) = struct('defaultValue', defaultValue, 'appliesTo', urdf.util.toText(appliesTo));
        end

        function setAttachPoint(obj, linkName)
            obj.attachPoint = urdf.util.toText(linkName);
        end

        function targetRobot = createInstance(obj, targetRobot, instanceName, paramValues, varargin)
            %CREATEINSTANCE Add a copy of the component to TARGETROBOT.
            %   PARAMVALUES is a struct of parameter values; parameters it
            %   leaves out use their defaults. Options:
            %   'AttachTo' link of TARGETROBOT to attach the instance to
            %   'Origin'   where the instance sits on that link
            %              (urdf.Origin or [x y z])
            if nargin < 4 || isempty(paramValues)
                paramValues = struct();
            end
            opts = urdf.util.parseOptions(struct('AttachTo', '', 'Origin', []), varargin, 'urdf.Component.createInstance');
            instanceName = urdf.util.toText(instanceName);

            given = fieldnames(paramValues);
            for k = 1:numel(given)
                if ~isKey(obj.parameters, given{k})
                    error('urdf:Component:unknownParameter', 'Component ''%s'' has no parameter ''%s''.', ...
                        obj.shadowRobot.getName(), given{k});
                end
            end

            robotCopy = obj.shadowRobot.clone();
            names = keys(obj.parameters);
            for k = 1:numel(names)
                definition = obj.parameters(names{k});
                value = definition.defaultValue;
                if isfield(paramValues, names{k})
                    value = paramValues.(names{k});
                end
                if ~robotCopy.applyParameterValue(definition.appliesTo, value)
                    error('urdf:Component:invalidParameterPath', 'Failed to apply parameter %s to path %s.', ...
                        names{k}, definition.appliesTo);
                end
            end

            if isempty(obj.attachPoint)
                root = robotCopy.getRootLink();
                if isempty(root)
                    attachLink = '';
                else
                    attachLink = root.getName();
                end
            else
                attachLink = obj.attachPoint;
            end

            robotCopy.addPrefixToChildren(instanceName);
            targetRobot.merge(robotCopy);

            if ~isempty(opts.AttachTo)
                if isempty(attachLink)
                    error('urdf:Component:noAttachPoint', ...
                        'Component ''%s'' has no single root link; call setAttachPoint first.', obj.shadowRobot.getName());
                end
                jointArgs = {};
                if ~isempty(opts.Origin)
                    jointArgs = {'Origin', opts.Origin};
                end
                targetRobot.addJoint(urdf.joints.Fixed([instanceName '_attach_joint'], ...
                    opts.AttachTo, [instanceName '_' attachLink], jointArgs{:}));
            end
        end

        function xml = serialize(obj)
            xml = obj.shadowRobot.serialize();
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            %BUILDFROMURDF Read a component definition: a <robot>-like
            %   element whose links and joints form the component, plus
            %   <parameter> elements (name, defaultValue, appliesTo) and an
            %   optional <attachPoint>.
            name = char(node.getAttribute('name'));
            obj = urdf.Component(name);
            obj.shadowRobot.populateFromXMLExcept(node, {'parameter', 'attachPoint'});

            paramNodes = node.getElementsByTagName('parameter');
            for i = 0:(paramNodes.getLength() - 1)
                paramNode = paramNodes.item(i);
                paramName = char(paramNode.getElementsByTagName('name').item(0).getTextContent());
                defaultValue = char(paramNode.getElementsByTagName('defaultValue').item(0).getTextContent());
                appliesTo = char(paramNode.getElementsByTagName('appliesTo').item(0).getTextContent());
                obj.addParameter(strtrim(paramName), strtrim(defaultValue), strtrim(appliesTo));
            end

            attachNodes = node.getElementsByTagName('attachPoint');
            if attachNodes.getLength() > 0
                obj.setAttachPoint(strtrim(char(attachNodes.item(0).getTextContent())));
            end
        end
    end
end
