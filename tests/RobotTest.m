classdef RobotTest < matlab.unittest.TestCase
    %ROBOTTEST Building, reading, writing, copying and renaming robots.

    properties
        Folder
    end

    methods (TestClassSetup)
        function addRepoToPath(testCase)
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(fileparts(mfilename('fullpath')), '..')));
        end
    end

    methods (TestMethodSetup)
        function makeFolder(testCase)
            fixture = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            testCase.Folder = fixture.Folder;
        end
    end

    methods (Static, Access = private)
        function robot = armRobot()
            robot = urdf.Robot('arm');
            robot.addMaterial('blue', 'Color', [0 0 1 1]);
            base = robot.addLink('base');
            base.addVisual(urdf.shapes.Cylinder(0.1, 0.05), 'Material', 'blue');
            upper = robot.addLink('upper');
            box = urdf.shapes.Box([0.05 0.05 0.3]);
            upper.addVisual(box, 'Origin', [0 0 0.15], 'Material', 'blue');
            upper.addCollision(box, 'Origin', [0 0 0.15]);
            upper.setInertialFromShape(0.5, box, [0 0 0.15]);
            robot.addJoint(urdf.joints.Revolute('shoulder', 'base', 'upper', -pi/2, pi/2, 5, 1, ...
                'Origin', [0 0 0.025], 'Axis', [0 1 0], 'Dynamics', [0.1 0]));
            robot.addTransmission(urdf.Transmission('shoulder_trans', 'shoulder', 'shoulder_motor', ...
                'MechanicalReduction', 50));
            gazebo = robot.addGazebo('upper');
            gazebo.addProperty('material', 'Gazebo/Blue');
        end
    end

    methods (Test)
        function testLookups(testCase)
            robot = RobotTest.armRobot();
            testCase.verifyEqual(robot.getLinkNames(), {'base', 'upper'});
            testCase.verifyEqual(robot.getJointNames(), {'shoulder'});
            testCase.verifyTrue(robot.hasLink('upper'));
            testCase.verifyFalse(robot.hasJoint('elbow'));
            testCase.verifyEqual(robot.getRootLink().getName(), 'base');
            testCase.verifyEqual(robot.getMaterial('blue').getColor(), [0 0 1 1]);
            testCase.verifyError(@() robot.getLink('elbow'), 'urdf:Robot:unknownLink');
            testCase.verifyError(@() urdf.Robot(''), 'urdf:Robot:missingName');
        end

        function testWriteAndReadBack(testCase)
            robot = RobotTest.armRobot();
            file1 = fullfile(testCase.Folder, 'arm.urdf');
            robot.write(file1);
            loaded = urdf.Robot.buildFromURDF(file1);

            testCase.verifyClass(loaded.getLink('upper'), 'urdf.Link');
            testCase.verifyClass(loaded.getJoint('shoulder'), 'urdf.joints.Revolute');
            testCase.verifyEqual(loaded.getJoint('shoulder').getLimit().effort, 5);
            testCase.verifyEqual(loaded.getLink('upper').getInertial().getMass(), 0.5);
            testCase.verifyNumElements(loaded.getTransmissions(), 1);
            transmissions = loaded.getTransmissions();
            testCase.verifyEqual(transmissions{1}.getJointNames(), {'shoulder'});

            file2 = fullfile(testCase.Folder, 'arm2.urdf');
            loaded.write(file2);
            differences = urdf.util.compareURDF(file1, file2);
            testCase.verifyEmpty(differences.missing_in_file1);
            testCase.verifyEmpty(differences.missing_in_file2);
            testCase.verifyEmpty(differences.attribute_differences);
            testCase.verifyEmpty(differences.text_differences);
        end

        function testCompareFindsChanges(testCase)
            robot = RobotTest.armRobot();
            file1 = fullfile(testCase.Folder, 'a.urdf');
            robot.write(file1);
            robot.getJoint('shoulder').setEffort(9);
            file2 = fullfile(testCase.Folder, 'b.urdf');
            robot.write(file2);
            differences = urdf.util.compareURDF(file1, file2);
            testCase.verifyNotEmpty(differences.attribute_differences);
        end

        function testCloneIsIndependent(testCase)
            robot = RobotTest.armRobot();
            copy = robot.clone();
            copy.getJoint('shoulder').setEffort(99);
            testCase.verifyEqual(robot.getJoint('shoulder').getLimit().effort, 5);
        end

        function testDescribe(testCase)
            text = RobotTest.armRobot().describe();
            testCase.verifySubstring(text, 'root link: base');
            testCase.verifySubstring(text, 'base --[revolute shoulder]--> upper');
        end

        function testRemoveAndConfigure(testCase)
            robot = RobotTest.armRobot();
            robot.configureJoint('shoulder', -1, 1, 2, 3);
            testCase.verifyEqual(robot.getJoint('shoulder').getLimit(), ...
                struct('lower', -1, 'upper', 1, 'effort', 2, 'velocity', 3));
            robot.removeJoint('shoulder');
            robot.removeLink('upper');
            testCase.verifyEqual(robot.getLinkNames(), {'base'});
        end

        function testPrefixUpdatesEveryReference(testCase)
            robot = RobotTest.armRobot();
            robot.addPrefixToChildren('left');
            testCase.verifyEqual(robot.getLinkNames(), {'left_base', 'left_upper'});
            joint = robot.getJoint('left_shoulder');
            testCase.verifyEqual(joint.getParentLink(), 'left_base');
            testCase.verifyEqual(joint.getChildLink(), 'left_upper');
            transmissions = robot.getTransmissions();
            testCase.verifyEqual(transmissions{1}.getJointNames(), {'left_shoulder'});
            testCase.verifyEqual(transmissions{1}.getName(), 'left_shoulder_trans');
            gazebos = robot.findChildren('gazebo');
            testCase.verifyEqual(gazebos{1}.getReference(), 'left_upper');
            testCase.verifyTrue(robot.validate());
        end

        function testMergeKeepsOneCopyOfSharedMaterials(testCase)
            robot = RobotTest.armRobot();
            other = RobotTest.armRobot();
            other.addPrefixToChildren('second');
            robot.merge(other);
            testCase.verifyNumElements(robot.getMaterials(), 1);
            testCase.verifyNumElements(robot.getLinks(), 4);
        end

        function testApplyParameterValue(testCase)
            robot = RobotTest.armRobot();
            testCase.verifyTrue(robot.applyParameterValue('base.visual.geometry.cylinder.radius', 0.2));
            testCase.verifyEqual(robot.getLink('base').getVisual(1).getShape().getRadius(), 0.2);
            testCase.verifyFalse(robot.applyParameterValue('nothing.here.radius', 1));
        end

        function testReadErrors(testCase)
            testCase.verifyError(@() urdf.Robot.buildFromURDF(fullfile(testCase.Folder, 'missing.urdf')), ...
                'urdf:util:readXML:fileNotFound');
            notRobot = fullfile(testCase.Folder, 'not_robot.xml');
            fid = fopen(notRobot, 'w');
            fprintf(fid, '<?xml version="1.0"?>\n<sdf version="1.9"/>\n');
            fclose(fid);
            testCase.verifyError(@() urdf.Robot.buildFromURDF(notRobot), 'urdf:Robot:notARobot');
        end

        function testRigidBodyTreeImport(testCase)
            testCase.assumeTrue(exist('importrobot', 'file') > 0, 'Needs Robotics System Toolbox.');
            tree = urdf.util.toRigidBodyTree(RobotTest.armRobot());
            testCase.verifyEqual(tree.NumBodies, 1);
            testCase.verifyEqual(tree.BaseName, 'base');
        end
    end
end
