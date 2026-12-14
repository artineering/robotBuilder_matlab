function node = findNodeFromRobotRoot(model, path)
%FINDNODEFROMROBOTROOT Find the element a dotted path points to.
%   node = urdf.util.findNodeFromRobotRoot(robot, 'my_robot.base.visual.geometry')
%   The first part of PATH must be the model's name. Each following part
%   names a child, by name first and then by type. If the last part is an
%   attribute of the element reached so far, that element is returned.
%   A NULL urdf.URDFTag is returned when the path leads nowhere (test it
%   with urdf.util.isNullTag).

    node = urdf.URDFTag;
    levels = strsplit(urdf.util.toText(path), '.');
    if ~strcmp(model.getName(), levels{1})
        return;
    end
    current = model;
    for index = 2:numel(levels)
        child = current.findChildByKey(levels{index});
        if isempty(child)
            if index == numel(levels) && current.hasAttribute(levels{index})
                node = current;
            end
            return;
        end
        current = child;
    end
    node = current;
end
