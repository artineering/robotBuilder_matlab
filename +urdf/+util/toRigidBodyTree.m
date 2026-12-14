function tree = toRigidBodyTree(robot, varargin)
%TORIGIDBODYTREE Convert a urdf.Robot to a rigidBodyTree with importrobot.
%   tree = urdf.util.toRigidBodyTree(robot)
%   tree = urdf.util.toRigidBodyTree(robot, 'MeshPath', {meshFolder}, ...)
%
%   Extra arguments are passed to importrobot. Needs Robotics System
%   Toolbox. To import into Simscape Multibody instead, write the robot
%   with robot.write(file) and call smimport(file).

    if ~exist('importrobot', 'file')
        error('urdf:util:toRigidBodyTree:noToolbox', 'toRigidBodyTree needs Robotics System Toolbox (importrobot).');
    end
    filename = [tempname() '.urdf'];
    cleaner = onCleanup(@() delete(filename));
    robot.write(filename);
    tree = importrobot(filename, varargin{:});
end
