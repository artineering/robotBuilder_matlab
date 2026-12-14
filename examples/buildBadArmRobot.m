function robot = buildBadArmRobot()
%BUILDBADARMROBOT Example robot with deliberate design mistakes: a small
%   desk arm with a wrist camera and a two-finger gripper, built the way a
%   first draft often goes wrong.
%
%   robot = buildBadArmRobot();
%   robot.validate();                   % prints the problems the validator finds
%   robot.write('werobot_bad_arm.urdf');
%
%   write() does not validate, so the file is written even though the robot
%   is invalid. Open the file in the robot viewer (with the
%   werobot_rover_description folder next to it, for the camera mesh) to
%   see every mistake marked on the model, including the ones only a 3D
%   check can find.
%
%   Each mistake is marked "MISTAKE n" below, with the fix.
%
%   Found by robot.validate() (and by the viewer):
%     1. shoulder_pitch_joint has its lower limit above its upper limit.
%     2. elbow_transmission names joint 'elbow', which does not exist.
%     3. base_link is the root and has an inertial (no massless root).
%     4. wrist_link moves but has no inertial.
%   Found only by the viewer's 3D checks:
%     5. upper_arm's center of mass is given in millimetres.
%     6. forearm's inertia is computed from a box in millimetres.
%     7. The camera mesh is in millimetres but has scale 1.
%     8. right_finger is placed on top of left_finger (copy-paste).
%     9. shoulder_link has a visual but no collision.
%
%   Dimensions in meters, masses in kg, angles in radians, except where a
%   mistake says otherwise.

    robot = urdf.Robot('werobot_bad_arm');

    robot.addMaterial('arm_white', 'Color', [0.9 0.9 0.9 1]);
    robot.addMaterial('joint_blue', 'Color', [0.1 0.3 0.8 1]);
    robot.addMaterial('camera_black', 'Color', [0.05 0.05 0.05 1]);

    %% Base
    % MISTAKE 3: the base is the root link and carries mass. KDL ignores
    % the root's inertial. Fix: add a massless base_footprint root and a
    % fixed joint to base_link, as buildRoverRobot does.
    base = robot.addLink('base_link');
    baseShape = urdf.shapes.Cylinder(0.08, 0.05);
    base.addVisual(baseShape, 'Material', 'joint_blue');
    base.addCollision(baseShape);
    base.setInertialFromShape(2.0, baseShape);

    %% Shoulder
    % MISTAKE 9: the shoulder has a visual but no collision, so it can pass
    % through things in simulation. Fix: shoulder.addCollision(shoulderShape).
    shoulder = robot.addLink('shoulder_link');
    shoulderShape = urdf.shapes.Box([0.06 0.06 0.06]);
    shoulder.addVisual(shoulderShape, 'Material', 'joint_blue');
    shoulder.setInertialFromShape(0.4, shoulderShape);
    robot.addJoint(urdf.joints.Revolute('shoulder_yaw_joint', 'base_link', 'shoulder_link', ...
        -pi, pi, 10, 1.5, ...
        'Origin', [0 0 0.055], 'Axis', [0 0 1]));

    %% Upper arm
    upperLength = 0.25;
    upperArm = robot.addLink('upper_arm');
    upperShape = urdf.shapes.Cylinder(0.025, upperLength);
    upperArm.addVisual(upperShape, 'Origin', [0 0 upperLength / 2], 'Material', 'arm_white');
    upperArm.addCollision(upperShape, 'Origin', [0 0 upperLength / 2]);
    % MISTAKE 5: the center of mass is in millimetres (125 means 125 m).
    % Fix: [0 0 upperLength / 2].
    upperArm.setInertialFromShape(0.6, upperShape, [0 0 125]);
    % MISTAKE 1: lower and upper are swapped. Fix: -pi/2, pi/2.
    robot.addJoint(urdf.joints.Revolute('shoulder_pitch_joint', 'shoulder_link', 'upper_arm', ...
        pi/2, -pi/2, 8, 1.5, ...
        'Origin', [0 0 0.03], 'Axis', [0 1 0]));

    %% Forearm
    forearmLength = 0.20;
    forearm = robot.addLink('forearm');
    forearmShape = urdf.shapes.Box([0.04 0.04 forearmLength]);
    forearm.addVisual(forearmShape, 'Origin', [0 0 forearmLength / 2], 'Material', 'arm_white');
    forearm.addCollision(forearmShape, 'Origin', [0 0 forearmLength / 2]);
    % MISTAKE 6: the inertia comes from a box sized in millimetres, so it
    % is a million times too large. Fix: setInertialFromShape(0.4, forearmShape, ...).
    forearm.setInertialFromShape(0.4, urdf.shapes.Box([40 40 200]), [0 0 forearmLength / 2]);
    robot.addJoint(urdf.joints.Revolute('elbow_joint', 'upper_arm', 'forearm', ...
        -2.5, 2.5, 5, 2, ...
        'Origin', [0 0 upperLength], 'Axis', [0 1 0]));

    %% Wrist
    % MISTAKE 4: the wrist moves but has no inertial, so Gazebo and
    % Simscape treat it as massless or drop it. Fix: wrist.setInertialFromShape(0.05, wristShape, ...).
    wrist = robot.addLink('wrist_link');
    wristShape = urdf.shapes.Cylinder(0.02, 0.03);
    wrist.addVisual(wristShape, 'Origin', [0 0 0.015], 'Material', 'joint_blue');
    wrist.addCollision(wristShape, 'Origin', [0 0 0.015]);
    robot.addJoint(urdf.joints.Revolute('wrist_joint', 'forearm', 'wrist_link', ...
        -pi, pi, 1, 3, ...
        'Origin', [0 0 forearmLength], 'Axis', [0 0 1]));

    %% Wrist camera
    camera = robot.addLink('camera_link');
    cameraBox = urdf.shapes.Box([0.03 0.06 0.03]);
    % MISTAKE 7: camera_body.stl is in millimetres, so with scale 1 the
    % camera is 60 m wide. Fix: scale 0.001.
    camera.addVisual(urdf.shapes.Mesh( ...
        'package://werobot_rover_description/meshes/camera_body.stl', 1), ...
        'Material', 'camera_black');
    camera.addCollision(cameraBox);
    camera.setInertialFromShape(0.08, cameraBox);
    robot.addJoint(urdf.joints.Fixed('camera_joint', 'wrist_link', 'camera_link', ...
        'Origin', [0.04 0 0.02]));

    %% Gripper
    gripper = robot.addLink('gripper_link');
    gripperShape = urdf.shapes.Box([0.06 0.03 0.02]);
    gripper.addVisual(gripperShape, 'Origin', [0 0 0.01], 'Material', 'joint_blue');
    gripper.addCollision(gripperShape, 'Origin', [0 0 0.01]);
    gripper.setInertialFromShape(0.05, gripperShape, [0 0 0.01]);
    robot.addJoint(urdf.joints.Fixed('gripper_joint', 'wrist_link', 'gripper_link', ...
        'Origin', [0 0 0.03]));

    addFinger(robot, 'left', [0 0.01 0.02], [0 1 0]);
    % MISTAKE 8: copied from the left finger and only the axis changed, so
    % both fingers sit in the same place. Fix: [0 -0.01 0.02].
    addFinger(robot, 'right', [0 0.01 0.02], [0 -1 0]);

    %% ros_control transmissions
    robot.addTransmission(urdf.Transmission('shoulder_pitch_transmission', ...
        'shoulder_pitch_joint', 'shoulder_pitch_motor'));
    % MISTAKE 2: the joint name has a typo. Fix: 'elbow_joint'.
    robot.addTransmission(urdf.Transmission('elbow_transmission', 'elbow', 'elbow_motor'));
end

function addFinger(robot, side, xyz, openAxis)
% One gripper finger on a prismatic joint that opens along OPENAXIS.
    finger = robot.addLink([side '_finger']);
    shape = urdf.shapes.Box([0.01 0.01 0.04]);
    finger.addVisual(shape, 'Origin', [0 0 0.02], 'Material', 'arm_white');
    finger.addCollision(shape, 'Origin', [0 0 0.02]);
    finger.setInertialFromShape(0.01, shape, [0 0 0.02]);
    robot.addJoint(urdf.joints.Prismatic([side '_finger_joint'], 'gripper_link', [side '_finger'], ...
        0, 0.02, 10, 0.05, ...
        'Origin', xyz, 'Axis', openAxis));
end
