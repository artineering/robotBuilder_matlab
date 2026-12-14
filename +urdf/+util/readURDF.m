function robot = readURDF(filename)
%READURDF Read a URDF file into a urdf.Robot.
%   robot = urdf.util.readURDF('my_robot.urdf')
    robot = urdf.Robot.buildFromURDF(filename);
end
