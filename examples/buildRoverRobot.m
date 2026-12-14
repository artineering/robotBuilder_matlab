function robot = buildRoverRobot()
%BUILDROVERROBOT Detailed example robot: a differential-drive rover with a
%   pan-tilt camera, built with robotBuilder.
%
%   robot = buildRoverRobot();
%   robot.validate();                 % prints "Robot 'werobot_rover' is valid ..."
%   robot.describe();                 % prints the kinematic tree
%   robot.write('werobot_rover.urdf');
%
%   It shows each part of a detailed URDF spec: shared materials, links
%   with visual, collision and inertial (computed from the shapes), a mesh
%   visual, continuous, revolute and fixed joints with limits, dynamics and
%   a safety controller, ros_control transmissions, and Gazebo settings
%   with a gz-sim diff-drive plugin. A massless base_footprint is the root,
%   as ROS tools expect.
%
%   Dimensions in meters, masses in kg, angles in radians.

    robot = urdf.Robot('werobot_rover');

    %% Materials, defined once and used by name
    robot.addMaterial('chassis_grey', 'Color', [0.35 0.37 0.40 1]);
    robot.addMaterial('tyre_black', 'Color', [0.05 0.05 0.05 1]);
    robot.addMaterial('accent_orange', 'Color', [1.00 0.45 0.00 1]);

    %% Chassis
    wheelRadius = 0.06;
    wheelWidth = 0.04;
    chassisSize = [0.40 0.30 0.10];
    chassisHeight = 0.08;   % chassis center above the ground

    robot.addLink('base_footprint');   % ground-level root frame, no mass

    chassis = robot.addLink('base_link');
    chassisShape = urdf.shapes.Box(chassisSize);
    chassis.addVisual(chassisShape, 'Material', 'chassis_grey');
    chassis.addCollision(chassisShape);
    chassis.setInertialFromShape(4.0, chassisShape);
    robot.addJoint(urdf.joints.Fixed('base_footprint_joint', 'base_footprint', 'base_link', ...
        'Origin', [0 0 chassisHeight]));

    %% Drive wheels
    wheelY = chassisSize(2) / 2 + 0.005 + wheelWidth / 2;
    addWheel(robot, 'left', wheelY, wheelRadius, wheelWidth, chassisHeight);
    addWheel(robot, 'right', -wheelY, wheelRadius, wheelWidth, chassisHeight);

    %% Caster ball at the front
    casterRadius = 0.025;
    caster = robot.addLink('caster_wheel');
    casterShape = urdf.shapes.Sphere(casterRadius);
    caster.addVisual(casterShape, 'Material', 'chassis_grey');
    caster.addCollision(casterShape);
    caster.setInertialFromShape(0.05, casterShape);
    robot.addJoint(urdf.joints.Fixed('caster_joint', 'base_link', 'caster_wheel', ...
        'Origin', [0.15 0 casterRadius - chassisHeight]));

    %% Camera mast with pan and tilt
    mastLength = 0.20;
    mast = robot.addLink('camera_mast');
    mastShape = urdf.shapes.Cylinder(0.015, mastLength);
    mast.addVisual(mastShape, 'Material', 'accent_orange');
    mast.addCollision(mastShape);
    mast.setInertialFromShape(0.10, mastShape);
    robot.addJoint(urdf.joints.Fixed('camera_mast_joint', 'base_link', 'camera_mast', ...
        'Origin', [0.10 0 chassisSize(3) / 2 + mastLength / 2]));

    pan = robot.addLink('pan_link');
    panShape = urdf.shapes.Box([0.04 0.04 0.02]);
    pan.addVisual(panShape, 'Material', 'chassis_grey');
    pan.addCollision(panShape);
    pan.setInertialFromShape(0.05, panShape);
    robot.addJoint(urdf.joints.Revolute('pan_joint', 'camera_mast', 'pan_link', ...
        -pi/2, pi/2, 1.5, 2.0, ...
        'Origin', [0 0 mastLength / 2 + 0.01], 'Axis', [0 0 1], ...
        'Dynamics', struct('damping', 0.05, 'friction', 0.01), ...
        'SafetyController', struct('soft_lower_limit', -1.5, 'soft_upper_limit', 1.5, ...
                                   'k_position', 15, 'k_velocity', 10)));

    tilt = robot.addLink('tilt_link');
    tiltShape = urdf.shapes.Box([0.03 0.05 0.02]);
    tilt.addVisual(tiltShape, 'Material', 'chassis_grey');
    tilt.addCollision(tiltShape);
    tilt.setInertialFromShape(0.04, tiltShape);
    robot.addJoint(urdf.joints.Revolute('tilt_joint', 'pan_link', 'tilt_link', ...
        -0.5, 1.0, 1.0, 2.0, ...
        'Origin', [0 0 0.02], 'Axis', [0 1 0], ...
        'Dynamics', [0.05 0.01]));

    camera = robot.addLink('camera_link');
    cameraBox = urdf.shapes.Box([0.03 0.06 0.03]);
    camera.addVisual(urdf.shapes.Mesh( ...
        'package://werobot_rover_description/meshes/camera_body.stl', 0.001), ...
        'Material', 'tyre_black');
    camera.addCollision(cameraBox);
    camera.setInertialFromShape(0.08, cameraBox);
    robot.addJoint(urdf.joints.Fixed('camera_joint', 'tilt_link', 'camera_link', ...
        'Origin', [0.02 0 0.025]));

    %% ros_control transmissions for the drive wheels
    robot.addTransmission(urdf.Transmission('left_wheel_transmission', 'left_wheel_joint', 'left_wheel_motor', ...
        'HardwareInterface', 'hardware_interface/VelocityJointInterface'));
    robot.addTransmission(urdf.Transmission('right_wheel_transmission', 'right_wheel_joint', 'right_wheel_motor', ...
        'HardwareInterface', 'hardware_interface/VelocityJointInterface'));

    %% Gazebo settings
    casterGazebo = robot.addGazebo('caster_wheel');
    casterGazebo.addProperty('mu1', 0.0);
    casterGazebo.addProperty('mu2', 0.0);

    driveGazebo = robot.addGazebo('');
    driveGazebo.addPlugin('gz::sim::systems::DiffDrive', 'gz-sim-diff-drive-system', struct( ...
        'left_joint', 'left_wheel_joint', ...
        'right_joint', 'right_wheel_joint', ...
        'wheel_separation', 2 * wheelY, ...
        'wheel_radius', wheelRadius, ...
        'topic', 'cmd_vel'));
end

function addWheel(robot, side, y, radius, width, chassisHeight)
% One drive wheel: a cylinder whose local z axis is the axle.
    wheel = robot.addLink([side '_wheel']);
    shape = urdf.shapes.Cylinder(radius, width);
    wheel.addVisual(shape, 'Material', 'tyre_black');
    wheel.addCollision(shape);
    wheel.setInertialFromShape(0.30, shape);

    % Rotating the joint frame by -90 degrees about x points the wheel's
    % z axis along the robot's +y axis, so both wheels spin about z.
    robot.addJoint(urdf.joints.Continuous([side '_wheel_joint'], 'base_link', [side '_wheel'], ...
        'Origin', urdf.Origin.at([0 y radius - chassisHeight], [-pi/2 0 0]), ...
        'Axis', [0 0 1], ...
        'Limit', struct('effort', 2.0, 'velocity', 20.0), ...
        'Dynamics', struct('damping', 0.01, 'friction', 0.0)));
end
