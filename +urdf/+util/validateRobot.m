function [isValid, issues] = validateRobot(robot, printIssues)
%VALIDATEROBOT Check a urdf.Robot for the problems URDF parsers reject,
%   plus common mistakes that load but simulate badly.
%
%   [isValid, issues] = urdf.util.validateRobot(robot)
%   [isValid, issues] = urdf.util.validateRobot(robot, true)  % also prints
%
%   ISSUES is a struct array with fields severity ('error' or 'warning')
%   and message. ISVALID is true when there are no errors.
%
%   Errors match what the ROS URDF parser (urdfdom, used by check_urdf,
%   robot_state_publisher and Gazebo) refuses: missing or duplicate names,
%   joints that refer to missing links, a link with two parents, zero or
%   several root links, a kinematic loop, revolute and prismatic joints
%   without effort and velocity limits, visuals and collisions without
%   exactly one shape, undefined materials, and invalid values.
%   Warnings flag things that load but cause trouble in simulation, such
%   as moving links without mass or inertia tensors that are not
%   physically possible.

    if nargin < 2
        printIssues = false;
    end
    issues = struct('severity', {}, 'message', {});

    if isempty(robot.getName())
        issues = addIssue(issues, 'error', 'The robot has no name.');
    end

    links = robot.getLinks();
    joints = robot.getJoints();
    if isempty(links)
        issues = addIssue(issues, 'error', 'The robot has no links.');
    end

    linkNames = cell(1, numel(links));
    for k = 1:numel(links)
        linkNames{k} = links{k}.getName();
    end
    jointNames = cell(1, numel(joints));
    for k = 1:numel(joints)
        jointNames{k} = joints{k}.getName();
    end
    issues = checkUnique(issues, linkNames, 'link');
    issues = checkUnique(issues, jointNames, 'joint');

    materialNames = {};
    materials = robot.getMaterials();
    for k = 1:numel(materials)
        material = materials{k};
        materialNames{end + 1} = material.getName(); %#ok<AGROW>
        if material.isReference()
            issues = addIssue(issues, 'warning', sprintf( ...
                'Material ''%s'' is defined on the robot without a color or texture.', material.getName()));
        end
        issues = checkMaterialValues(issues, material, sprintf('material ''%s''', material.getName()));
    end

    %% Joints
    childNames = cell(1, numel(joints));
    parentNames = cell(1, numel(joints));
    for k = 1:numel(joints)
        joint = joints{k};
        name = joint.getName();
        jointType = joint.getAttribute('type', '');
        parentName = joint.getParentLink();
        childName = joint.getChildLink();
        parentNames{k} = parentName;
        childNames{k} = childName;
        where = sprintf('Joint ''%s''', name);

        if ~any(strcmp(jointType, urdf.Joint.validTypes()))
            issues = addIssue(issues, 'error', sprintf('%s has unknown type ''%s''.', where, jointType));
        end
        if isempty(parentName)
            issues = addIssue(issues, 'error', sprintf('%s has no parent link.', where));
        elseif ~any(strcmp(linkNames, parentName))
            issues = addIssue(issues, 'error', sprintf('%s refers to parent link ''%s'', which does not exist.', where, parentName));
        end
        if isempty(childName)
            issues = addIssue(issues, 'error', sprintf('%s has no child link.', where));
        elseif ~any(strcmp(linkNames, childName))
            issues = addIssue(issues, 'error', sprintf('%s refers to child link ''%s'', which does not exist.', where, childName));
        end
        if ~isempty(parentName) && strcmp(parentName, childName)
            issues = addIssue(issues, 'error', sprintf('%s connects link ''%s'' to itself.', where, parentName));
        end

        issues = checkOrigin(issues, joint.findChild('origin'), where);
        axisTag = joint.findChild('axis');
        if ~isempty(axisTag)
            [xyz, ok] = numbersOf(axisTag, 'xyz');
            if ~ok || numel(xyz) ~= 3
                issues = addIssue(issues, 'error', sprintf('%s has an axis that is not 3 numbers.', where));
            elseif norm(xyz) == 0
                issues = addIssue(issues, 'error', sprintf('%s has a zero axis.', where));
            end
        end

        limit = joint.findChild('limit');
        if any(strcmp(jointType, {'revolute', 'prismatic'}))
            if isempty(limit)
                issues = addIssue(issues, 'error', sprintf('%s is %s and needs a <limit> with effort and velocity.', where, jointType));
            end
        end
        if ~isempty(limit)
            requiresLimits = any(strcmp(jointType, {'revolute', 'prismatic'}));
            values = struct();
            fields = {'lower', 'upper', 'effort', 'velocity'};
            for f = 1:numel(fields)
                [value, ok] = numbersOf(limit, fields{f});
                if ~ok || numel(value) > 1
                    issues = addIssue(issues, 'error', sprintf('%s has an invalid limit %s.', where, fields{f}));
                    value = [];
                end
                values.(fields{f}) = value;
            end
            if requiresLimits && isempty(values.effort)
                issues = addIssue(issues, 'error', sprintf('%s needs an effort limit.', where));
            end
            if requiresLimits && isempty(values.velocity)
                issues = addIssue(issues, 'error', sprintf('%s needs a velocity limit.', where));
            end
            if ~isempty(values.effort) && values.effort < 0
                issues = addIssue(issues, 'error', sprintf('%s has a negative effort limit.', where));
            end
            if ~isempty(values.velocity) && values.velocity < 0
                issues = addIssue(issues, 'error', sprintf('%s has a negative velocity limit.', where));
            end
            if requiresLimits && ~isempty(values.lower) && ~isempty(values.upper) && values.lower > values.upper
                issues = addIssue(issues, 'error', sprintf('%s has a lower limit above its upper limit.', where));
            end
            if requiresLimits && ~isempty(values.effort) && values.effort == 0
                issues = addIssue(issues, 'warning', sprintf('%s has an effort limit of 0, so it cannot be driven.', where));
            end
            if requiresLimits && ~isempty(values.velocity) && values.velocity == 0
                issues = addIssue(issues, 'warning', sprintf('%s has a velocity limit of 0, so it cannot move.', where));
            end
            if requiresLimits && isempty(values.lower) && isempty(values.upper)
                issues = addIssue(issues, 'warning', sprintf('%s has no lower or upper limit, so both default to 0.', where));
            end
        end

        safety = joint.findChild('safety_controller');
        if ~isempty(safety) && ~safety.hasAttribute('k_velocity')
            issues = addIssue(issues, 'error', sprintf('%s has a safety controller without k_velocity.', where));
        end

        mimic = joint.findChild('mimic');
        if ~isempty(mimic)
            target = mimic.getAttribute('joint', '');
            if isempty(target)
                issues = addIssue(issues, 'error', sprintf('%s has a mimic without a joint.', where));
            elseif strcmp(target, name)
                issues = addIssue(issues, 'error', sprintf('%s mimics itself.', where));
            elseif ~any(strcmp(jointNames, target))
                issues = addIssue(issues, 'error', sprintf('%s mimics joint ''%s'', which does not exist.', where, target));
            end
        end
    end

    %% Tree structure
    for k = 1:numel(linkNames)
        parentsOfLink = sum(strcmp(childNames, linkNames{k}));
        if parentsOfLink > 1
            issues = addIssue(issues, 'error', sprintf('Link ''%s'' is the child of %d joints; a link can have only one parent.', ...
                linkNames{k}, parentsOfLink));
        end
    end
    isRoot = false(1, numel(linkNames));
    for k = 1:numel(linkNames)
        isRoot(k) = ~any(strcmp(childNames, linkNames{k}));
    end
    roots = linkNames(isRoot);
    if ~isempty(links) && isempty(roots)
        issues = addIssue(issues, 'error', 'There is no root link: every link is the child of a joint, so the joints form a loop.');
    elseif numel(roots) > 1
        issues = addIssue(issues, 'error', sprintf('There are %d root links (%s); connect them so exactly one remains.', ...
            numel(roots), strjoin(roots, ', ')));
    end
    if numel(roots) == 1
        reached = reachableLinks(roots{1}, parentNames, childNames);
        unreached = setdiff(linkNames, reached);
        if ~isempty(unreached)
            issues = addIssue(issues, 'error', sprintf('Links %s are not connected to root link ''%s'' (the joints form a loop).', ...
                strjoin(unreached, ', '), roots{1}));
        end
    end

    %% Links
    for k = 1:numel(links)
        link = links{k};
        name = link.getName();
        where = sprintf('Link ''%s''', name);
        inertials = link.findChildren('inertial');
        if numel(inertials) > 1
            issues = addIssue(issues, 'error', sprintf('%s has more than one <inertial>.', where));
        end
        if ~isempty(inertials)
            issues = checkInertial(issues, inertials{1}, where);
            if numel(roots) == 1 && strcmp(name, roots{1})
                issues = addIssue(issues, 'warning', sprintf( ...
                    ['%s is the root link and has an inertial. KDL (used by robot_state_publisher) ignores it; ' ...
                     'add a massless root link such as base_footprint with a fixed joint.'], where));
            end
        else
            idx = find(strcmp(childNames, name), 1);
            if ~isempty(idx) && ~strcmp(joints{idx}.getAttribute('type', ''), 'fixed')
                issues = addIssue(issues, 'warning', sprintf( ...
                    '%s moves (joint ''%s'') but has no inertial, so Gazebo and Simscape will treat it as massless or drop it.', ...
                    where, joints{idx}.getName()));
            end
        end

        elements = [link.getVisuals(), link.getCollisions()];
        for e = 1:numel(elements)
            element = elements{e};
            label = sprintf('%s %s %d', where, element.type, e);
            issues = checkOrigin(issues, element.findChild('origin'), label);
            issues = checkGeometry(issues, element.findChildren('geometry'), label);
            if strcmp(element.type, 'visual')
                material = element.findChild('material');
                if ~isempty(material)
                    issues = checkMaterialValues(issues, material, label);
                    if material.isReference()
                        materialName = material.getName();
                        if isempty(materialName)
                            issues = addIssue(issues, 'error', sprintf('%s has a material with no name, color or texture.', label));
                        elseif ~any(strcmp(materialNames, materialName))
                            issues = addIssue(issues, 'error', sprintf( ...
                                '%s uses material ''%s'', which is not defined on the robot.', label, materialName));
                        end
                    end
                end
            end
        end
    end

    %% Transmissions and Gazebo references
    transmissions = robot.getTransmissions();
    for k = 1:numel(transmissions)
        tags = transmissions{k}.findChildren('joint');
        if isempty(tags)
            issues = addIssue(issues, 'error', sprintf('Transmission ''%s'' has no joint.', transmissions{k}.getName()));
        end
        for m = 1:numel(tags)
            if ~any(strcmp(jointNames, tags{m}.getName()))
                issues = addIssue(issues, 'error', sprintf('Transmission ''%s'' refers to joint ''%s'', which does not exist.', ...
                    transmissions{k}.getName(), tags{m}.getName()));
            end
        end
    end
    gazebos = robot.findChildren('gazebo');
    for k = 1:numel(gazebos)
        ref = gazebos{k}.getAttribute('reference', '');
        if ~isempty(ref) && ~any(strcmp(linkNames, ref)) && ~any(strcmp(jointNames, ref))
            issues = addIssue(issues, 'warning', sprintf('A <gazebo> block refers to ''%s'', which is not a link or joint.', ref));
        end
    end

    isValid = ~any(strcmp({issues.severity}, 'error'));

    if printIssues
        if isempty(issues)
            fprintf('Robot ''%s'' is valid: %d links, %d joints.\n', robot.getName(), numel(links), numel(joints));
        else
            numErrors = sum(strcmp({issues.severity}, 'error'));
            fprintf('Robot ''%s'': %d error(s), %d warning(s).\n', robot.getName(), numErrors, numel(issues) - numErrors);
            for k = 1:numel(issues)
                fprintf('  %s: %s\n', upper(issues(k).severity), issues(k).message);
            end
        end
    end
end

function issues = addIssue(issues, severity, message)
    issues(end + 1) = struct('severity', severity, 'message', message);
end

function [values, ok] = numbersOf(tag, attrName)
% Parse a numeric attribute without throwing: OK is false for bad text.
    values = [];
    ok = true;
    if ~tag.hasAttribute(attrName)
        return;
    end
    try
        values = urdf.util.parseNumbers(tag.getAttribute(attrName));
    catch
        ok = false;
    end
end

function issues = checkUnique(issues, names, kind)
    if any(cellfun(@isempty, names))
        issues = addIssue(issues, 'error', sprintf('A %s has no name.', kind));
    end
    names = names(~cellfun(@isempty, names));
    if isempty(names)
        return;
    end
    [uniqueNames, ~, idx] = unique(names);
    counts = accumarray(idx(:), 1);
    for k = find(counts(:)' > 1)
        issues = addIssue(issues, 'error', sprintf('There are %d %ss named ''%s''.', counts(k), kind, uniqueNames{k}));
    end
end

function issues = checkOrigin(issues, origin, where)
    if isempty(origin)
        return;
    end
    attrs = {'xyz', 'rpy'};
    for k = 1:numel(attrs)
        [values, ok] = numbersOf(origin, attrs{k});
        if ~ok || (origin.hasAttribute(attrs{k}) && numel(values) ~= 3)
            issues = addIssue(issues, 'error', sprintf('%s has an origin %s that is not 3 numbers.', where, attrs{k}));
        end
    end
end

function issues = checkGeometry(issues, geometries, where)
    if numel(geometries) ~= 1
        issues = addIssue(issues, 'error', sprintf('%s needs exactly one <geometry>.', where));
        return;
    end
    shapes = geometries{1}.children;
    if numel(shapes) ~= 1
        issues = addIssue(issues, 'error', sprintf('%s needs exactly one shape in its geometry, found %d.', where, numel(shapes)));
        return;
    end
    shape = shapes{1};
    switch shape.type
        case 'box'
            [sz, ok] = numbersOf(shape, 'size');
            if ~ok || numel(sz) ~= 3 || any(sz <= 0)
                issues = addIssue(issues, 'error', sprintf('%s has a box whose size is not 3 positive numbers.', where));
            end
        case 'cylinder'
            [r, okR] = numbersOf(shape, 'radius');
            [l, okL] = numbersOf(shape, 'length');
            if ~okR || ~okL || numel(r) ~= 1 || numel(l) ~= 1 || r <= 0 || l <= 0
                issues = addIssue(issues, 'error', sprintf('%s has a cylinder without a positive radius and length.', where));
            end
        case 'sphere'
            [r, ok] = numbersOf(shape, 'radius');
            if ~ok || numel(r) ~= 1 || r <= 0
                issues = addIssue(issues, 'error', sprintf('%s has a sphere without a positive radius.', where));
            end
        case 'mesh'
            if isempty(shape.getAttribute('filename', ''))
                issues = addIssue(issues, 'error', sprintf('%s has a mesh without a filename.', where));
            end
            [scale, ok] = numbersOf(shape, 'scale');
            if ~ok || (shape.hasAttribute('scale') && (numel(scale) ~= 3 || any(scale == 0)))
                issues = addIssue(issues, 'error', sprintf('%s has a mesh scale that is not 3 non-zero numbers.', where));
            end
        otherwise
            issues = addIssue(issues, 'error', sprintf('%s has an unknown shape <%s>.', where, shape.type));
    end
end

function issues = checkMaterialValues(issues, material, where)
    color = material.findChild('color');
    if isempty(color)
        return;
    end
    [rgba, ok] = numbersOf(color, 'rgba');
    if ~ok || numel(rgba) ~= 4 || any(rgba < 0 | rgba > 1)
        issues = addIssue(issues, 'error', sprintf('%s has a color that is not 4 numbers from 0 to 1.', where));
    end
end

function issues = checkInertial(issues, inertial, where)
    issues = checkOrigin(issues, inertial.findChild('origin'), [where ' inertial']);
    massTag = inertial.findChild('mass');
    if isempty(massTag)
        issues = addIssue(issues, 'error', sprintf('%s has an inertial without a mass.', where));
    else
        [mass, ok] = numbersOf(massTag, 'value');
        if ~ok || numel(mass) ~= 1
            issues = addIssue(issues, 'error', sprintf('%s has an invalid mass.', where));
        elseif mass < 0
            issues = addIssue(issues, 'error', sprintf('%s has a negative mass.', where));
        elseif mass == 0
            issues = addIssue(issues, 'warning', sprintf('%s has zero mass.', where));
        end
    end
    inertiaTag = inertial.findChild('inertia');
    if isempty(inertiaTag)
        issues = addIssue(issues, 'error', sprintf('%s has an inertial without an inertia tensor.', where));
        return;
    end
    fields = {'ixx', 'ixy', 'ixz', 'iyy', 'iyz', 'izz'};
    v = struct();
    for k = 1:numel(fields)
        [value, ok] = numbersOf(inertiaTag, fields{k});
        if ~ok || numel(value) ~= 1
            issues = addIssue(issues, 'error', sprintf('%s needs a single number for inertia %s.', where, fields{k}));
            return;
        end
        v.(fields{k}) = value;
    end
    I = [v.ixx v.ixy v.ixz; v.ixy v.iyy v.iyz; v.ixz v.iyz v.izz];
    d = eig(I);
    tol = 1e-12 * max(1, max(abs(I(:))));
    if any(d <= 0)
        issues = addIssue(issues, 'warning', sprintf('%s has an inertia tensor that is not positive definite.', where));
    elseif d(1) + d(2) < d(3) - tol || d(1) + d(3) < d(2) - tol || d(2) + d(3) < d(1) - tol
        issues = addIssue(issues, 'warning', sprintf( ...
            '%s has principal moments of inertia that break the triangle inequality, which no real body has.', where));
    end
end

function reached = reachableLinks(root, parentNames, childNames)
    reached = {root};
    frontier = {root};
    while ~isempty(frontier)
        current = frontier{1};
        frontier(1) = [];
        for k = 1:numel(parentNames)
            if strcmp(parentNames{k}, current) && ~isempty(childNames{k}) && ~any(strcmp(reached, childNames{k}))
                reached{end + 1} = childNames{k}; %#ok<AGROW>
                frontier{end + 1} = childNames{k}; %#ok<AGROW>
            end
        end
    end
end
