classdef Robot < urdf.URDFTag
    %ROBOT A complete robot description: materials, links, joints,
    %   transmissions and Gazebo extensions, written out as a URDF file.
    %
    %   Example:
    %       robot = urdf.Robot('my_robot');
    %       robot.addMaterial(urdf.Material('grey', 'Color', [0.5 0.5 0.5]));
    %       base = robot.addLink('base_link');
    %       base.addVisual(urdf.shapes.Box([0.4 0.3 0.1]), 'Material', 'grey');
    %       arm = robot.addLink('arm');
    %       robot.addJoint(urdf.joints.Revolute('shoulder', 'base_link', 'arm', ...
    %           -pi/2, pi/2, 10, 1, 'Origin', [0 0 0.1], 'Axis', [0 1 0]));
    %       robot.validate();              % prints any problems
    %       robot.write('my_robot.urdf');
    %
    %   robot = urdf.Robot.buildFromURDF('existing.urdf') reads a file.

    methods
        function obj = Robot(name)
            if nargin < 1 || isempty(name)
                error('urdf:Robot:missingName', 'A robot needs a name.');
            end
            obj@urdf.URDFTag('robot', name);
        end

        %% Adding elements
        function link = addLink(obj, link)
            %ADDLINK Add a urdf.Link, or create one from a name. Returns the link.
            if ischar(link) || isstring(link)
                link = urdf.Link(link);
            end
            if ~isa(link, 'urdf.Link')
                error('urdf:Robot:invalidLink', 'addLink needs a urdf.Link or a link name.');
            end
            obj.addChild(link);
        end

        function joint = addJoint(obj, joint)
            if ~isa(joint, 'urdf.Joint')
                error('urdf:Robot:invalidJoint', 'addJoint needs a urdf.Joint (see the urdf.joints package).');
            end
            obj.addChild(joint);
        end

        function material = addMaterial(obj, material, varargin)
            %ADDMATERIAL Add a named material visuals can refer to. Takes a
            %   urdf.Material, or a name followed by urdf.Material options.
            if ~isa(material, 'urdf.Material')
                material = urdf.Material(material, varargin{:});
            end
            if isempty(material.getName())
                error('urdf:Robot:unnamedMaterial', 'Materials defined on the robot need a name.');
            end
            obj.addChild(material);
        end

        function transmission = addTransmission(obj, transmission)
            if ~isa(transmission, 'urdf.Transmission')
                error('urdf:Robot:invalidTransmission', 'addTransmission needs a urdf.Transmission.');
            end
            obj.addChild(transmission);
        end

        function gazebo = addGazebo(obj, gazebo)
            %ADDGAZEBO Add a urdf.Gazebo block, or create one from a
            %   reference link or joint name ('' for robot-wide).
            if ~isa(gazebo, 'urdf.Gazebo')
                gazebo = urdf.Gazebo(gazebo);
            end
            obj.addChild(gazebo);
        end

        %% Looking things up
        function link = getLink(obj, linkName)
            link = obj.findChild('link', linkName);
            if isempty(link)
                error('urdf:Robot:unknownLink', 'Robot ''%s'' has no link ''%s''.', obj.getName(), urdf.util.toText(linkName));
            end
        end

        function joint = getJoint(obj, jointName)
            joint = obj.findChild('joint', jointName);
            if isempty(joint)
                error('urdf:Robot:unknownJoint', 'Robot ''%s'' has no joint ''%s''.', obj.getName(), urdf.util.toText(jointName));
            end
        end

        function material = getMaterial(obj, materialName)
            material = obj.findChild('material', materialName);
            if isempty(material)
                error('urdf:Robot:unknownMaterial', 'Robot ''%s'' has no material ''%s''.', obj.getName(), urdf.util.toText(materialName));
            end
        end

        function flag = hasLink(obj, linkName)
            flag = ~isempty(obj.findChild('link', linkName));
        end

        function flag = hasJoint(obj, jointName)
            flag = ~isempty(obj.findChild('joint', jointName));
        end

        function links = getLinks(obj)
            links = obj.findChildren('link');
        end

        function joints = getJoints(obj)
            joints = obj.findChildren('joint');
        end

        function materials = getMaterials(obj)
            materials = obj.findChildren('material');
        end

        function transmissions = getTransmissions(obj)
            transmissions = obj.findChildren('transmission');
        end

        function names = getLinkNames(obj)
            names = urdf.Robot.namesOf(obj.getLinks());
        end

        function names = getJointNames(obj)
            names = urdf.Robot.namesOf(obj.getJoints());
        end

        function removeLink(obj, linkName)
            obj.removeChild('link', linkName);
        end

        function removeJoint(obj, jointName)
            obj.removeChild('joint', jointName);
        end

        function configureJoint(obj, jointName, lowerLimit, upperLimit, effort, velocity)
            joint = obj.getJoint(jointName);
            joint.setLimit(struct('lower', lowerLimit, 'upper', upperLimit, ...
                'effort', effort, 'velocity', velocity));
        end

        function roots = getRootLinks(obj)
            %GETROOTLINKS Links that are not the child of any joint. A valid
            %   robot has exactly one.
            childNames = cellfun(@(j) j.getChildLink(), obj.getJoints(), 'UniformOutput', false);
            links = obj.getLinks();
            roots = {};
            for k = 1:numel(links)
                if ~any(strcmp(childNames, links{k}.getName()))
                    roots{end + 1} = links{k}; %#ok<AGROW>
                end
            end
        end

        function root = getRootLink(obj)
            %GETROOTLINK The root link, or [] if there is not exactly one.
            roots = obj.getRootLinks();
            root = [];
            if numel(roots) == 1
                root = roots{1};
            end
        end

        function joints = getChildJoints(obj, linkName)
            %GETCHILDJOINTS Joints whose parent is LINKNAME.
            allJoints = obj.getJoints();
            joints = {};
            for k = 1:numel(allJoints)
                if strcmp(allJoints{k}.getParentLink(), linkName)
                    joints{end + 1} = allJoints{k}; %#ok<AGROW>
                end
            end
        end

        %% Checking and output
        function [isValid, issues] = validate(obj)
            %VALIDATE Check the robot the way URDF parsers do (one root
            %   link, every joint refers to existing links, required limits
            %   present, valid geometry and inertia, ...).
            %   [isValid, issues] = robot.validate() returns the problems as a
            %   struct array with fields severity ('error' or 'warning') and
            %   message. Called with no outputs, it prints them.
            [isValid, issues] = urdf.util.validateRobot(obj, nargout == 0);
            if nargout == 0
                clear isValid
            end
        end

        function text = describe(obj)
            %DESCRIBE Text outline of the kinematic tree, like check_urdf.
            lines = {sprintf('robot name is: %s', obj.getName())};
            roots = obj.getRootLinks();
            for k = 1:numel(roots)
                lines{end + 1} = sprintf('root link: %s', roots{k}.getName()); %#ok<AGROW>
                lines = obj.describeChildren(roots{k}.getName(), '  ', lines, {roots{k}.getName()});
            end
            text = strjoin(lines, char(10));
            if nargout == 0
                fprintf('%s\n', text);
                clear text
            end
        end

        function write(obj, filename)
            %WRITE Write the robot to a URDF file.
            urdf.util.writeToURDFFile(obj, filename);
        end

        %% Copying, merging and parameters
        function newRobot = clone(obj)
            %CLONE Independent deep copy of the robot.
            filename = [tempname() '.urdf'];
            cleaner = onCleanup(@() delete(filename));
            urdf.util.writeToURDFFile(obj, filename);
            newRobot = urdf.Robot.buildFromURDF(filename);
        end

        function merge(obj, otherRobot)
            %MERGE Move every element of OTHERROBOT into this robot. A
            %   material that this robot already defines by the same name is
            %   not copied again.
            elements = otherRobot.children;
            for k = 1:numel(elements)
                element = elements{k};
                if strcmp(element.type, 'material') && ~isempty(obj.findChild('material', element.getName()))
                    continue;
                end
                obj.addChild(element);
            end
        end

        function addPrefixToChildren(obj, prefix)
            %ADDPREFIXTOCHILDREN Rename every link and joint to
            %   PREFIX_name and update all references to them (joint parent
            %   and child, mimic, transmissions, Gazebo references).
            %   Transmissions and their actuators get the prefix too.
            prefix = urdf.util.toText(prefix);
            linkMap = containers.Map('KeyType', 'char', 'ValueType', 'char');
            jointMap = containers.Map('KeyType', 'char', 'ValueType', 'char');
            links = obj.getLinks();
            for k = 1:numel(links)
                oldName = links{k}.getName();
                linkMap(oldName) = [prefix '_' oldName];
                links{k}.setName(linkMap(oldName));
            end
            joints = obj.getJoints();
            for k = 1:numel(joints)
                oldName = joints{k}.getName();
                jointMap(oldName) = [prefix '_' oldName];
                joints{k}.setName(jointMap(oldName));
            end
            for k = 1:numel(joints)
                joint = joints{k};
                joint.setParentLink(urdf.Robot.mapName(linkMap, joint.getParentLink()));
                joint.setChildLink(urdf.Robot.mapName(linkMap, joint.getChildLink()));
                mimic = joint.findChild('mimic');
                if ~isempty(mimic)
                    mimic.setAttribute('joint', urdf.Robot.mapName(jointMap, mimic.getAttribute('joint', '')));
                end
            end
            transmissions = obj.getTransmissions();
            for k = 1:numel(transmissions)
                transmissions{k}.setName([prefix '_' transmissions{k}.getName()]);
                actuators = transmissions{k}.findChildren('actuator');
                for m = 1:numel(actuators)
                    actuators{m}.setName([prefix '_' actuators{m}.getName()]);
                end
                tags = transmissions{k}.findChildren('joint');
                for m = 1:numel(tags)
                    tags{m}.setName(urdf.Robot.mapName(jointMap, tags{m}.getName()));
                end
            end
            gazebos = obj.findChildren('gazebo');
            for k = 1:numel(gazebos)
                ref = gazebos{k}.getAttribute('reference', '');
                if isKey(linkMap, ref)
                    gazebos{k}.setAttribute('reference', linkMap(ref));
                elseif isKey(jointMap, ref)
                    gazebos{k}.setAttribute('reference', jointMap(ref));
                end
            end
        end

        function success = applyParameterValue(obj, path, value)
            %APPLYPARAMETERVALUE Set the attribute a dotted path points to,
            %   for example 'base.visual.geometry.cylinder.radius'. Returns
            %   false if the path does not lead to an element.
            success = false;
            try
                if numel(strsplit(urdf.util.toText(path), '.')) < 2
                    return;
                end
                [node, attrName] = obj.resolvePath(path);
                if isempty(node)
                    return;
                end
                node.setAttribute(attrName, value);
                success = true;
            catch
                success = false;
            end
        end
    end

    methods (Access = private)
        function lines = describeChildren(obj, linkName, indent, lines, visited)
            joints = obj.getChildJoints(linkName);
            for k = 1:numel(joints)
                child = joints{k}.getChildLink();
                lines{end + 1} = sprintf('%s%s --[%s %s]--> %s', indent, linkName, ...
                    joints{k}.getType(), joints{k}.getName(), child); %#ok<AGROW>
                if any(strcmp(visited, child))
                    lines{end + 1} = sprintf('%s  (cycle back to %s)', indent, child); %#ok<AGROW>
                    continue;
                end
                lines = obj.describeChildren(child, [indent '  '], lines, [visited, {child}]);
            end
        end
    end

    methods (Static)
        function robot = buildFromURDF(source)
            %BUILDFROMURDF Read a robot from a URDF file name or a DOM element.
            if ischar(source) || isstring(source)
                node = urdf.util.readXML(source);
            else
                node = source;
            end
            if ~strcmp(char(node.getNodeName()), 'robot')
                error('urdf:Robot:notARobot', 'The root element is <%s>, not <robot>.', char(node.getNodeName()));
            end
            robot = urdf.Robot(char(node.getAttribute('name')));
            robot.populateFromXML(node);
        end
    end

    methods
        function populateFromXML(obj, node)
            obj.populateFromXMLExcept(node, {});
        end

        function populateFromXMLExcept(obj, node, skipTags)
            %POPULATEFROMXMLEXCEPT Add the elements under NODE, except
            %   those whose tag is in SKIPTAGS.
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                element = elements{k};
                if any(strcmp(char(element.getNodeName()), skipTags))
                    continue;
                end
                switch char(element.getNodeName())
                    case 'link'
                        obj.addChild(urdf.Link.buildFromURDF(element));
                    case 'joint'
                        obj.addChild(urdf.Joint.buildFromURDF(element));
                    case 'material'
                        obj.addChild(urdf.Material.buildFromURDF(element));
                    case 'transmission'
                        obj.addChild(urdf.Transmission.buildFromURDF(element));
                    case 'gazebo'
                        obj.addChild(urdf.Gazebo.buildFromURDF(element));
                    otherwise
                        obj.addChild(urdf.URDFTag.fromDOM(element));
                end
            end
        end
    end

    methods (Static, Access = private)
        function names = namesOf(elements)
            names = cell(1, numel(elements));
            for k = 1:numel(elements)
                names{k} = elements{k}.getName();
            end
        end

        function name = mapName(map, name)
            if isKey(map, name)
                name = map(name);
            end
        end
    end
end
