classdef ExampleRobotTest < matlab.unittest.TestCase
    %EXAMPLEROBOTTEST The example rover builds, validates and matches the
    %   checked-in URDF in examples/werobot_rover.urdf.

    properties
        Folder
        ExamplesFolder
    end

    methods (TestClassSetup)
        function addPaths(testCase)
            repo = fullfile(fileparts(mfilename('fullpath')), '..');
            testCase.ExamplesFolder = fullfile(repo, 'examples');
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(repo));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(testCase.ExamplesFolder));
        end
    end

    methods (TestMethodSetup)
        function makeFolder(testCase)
            fixture = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            testCase.Folder = fixture.Folder;
        end
    end

    methods (Test)
        function testRoverIsValid(testCase)
            robot = buildRoverRobot();
            [isValid, issues] = robot.validate();
            testCase.verifyTrue(isValid);
            testCase.verifyEmpty(issues, 'The example should not have warnings either.');
            testCase.verifyEqual(robot.getRootLink().getName(), 'base_footprint');
            testCase.verifyNumElements(robot.getLinks(), 9);
            testCase.verifyNumElements(robot.getJoints(), 8);
        end

        function testRoverMatchesCheckedInURDF(testCase)
            % If this fails after an intended change, regenerate the file with
            %   buildRoverRobot().write(fullfile('examples', 'werobot_rover.urdf'))
            generated = fullfile(testCase.Folder, 'werobot_rover.urdf');
            buildRoverRobot().write(generated);
            expected = fileread(fullfile(testCase.ExamplesFolder, 'werobot_rover.urdf'));
            testCase.verifyEqual(strrep(fileread(generated), char(13), ''), strrep(expected, char(13), ''));
        end

        function testCheckedInURDFReadsBack(testCase)
            loaded = urdf.Robot.buildFromURDF(fullfile(testCase.ExamplesFolder, 'werobot_rover.urdf'));
            testCase.verifyTrue(loaded.validate());
            pan = loaded.getJoint('pan_joint');
            testCase.verifyEqual(pan.getSafetyController().k_position, 15);
            testCase.verifyEqual(pan.getLimit().upper, pi/2, 'AbsTol', 1e-12);
            mesh = loaded.getLink('camera_link').getVisual(1).getShape();
            testCase.verifyClass(mesh, 'urdf.shapes.Mesh');
            testCase.verifyEqual(mesh.getScale(), [0.001 0.001 0.001]);
        end

        function testRoverImportsAsRigidBodyTree(testCase)
            testCase.assumeTrue(exist('importrobot', 'file') > 0, 'Needs Robotics System Toolbox.');
            tree = urdf.util.toRigidBodyTree(buildRoverRobot(), 'MeshPath', {testCase.ExamplesFolder});
            testCase.verifyEqual(tree.BaseName, 'base_footprint');
            testCase.verifyEqual(tree.NumBodies, 8);
            config = homeConfiguration(tree);
            T = getTransform(tree, config, 'camera_link', 'base_footprint');
            testCase.verifyEqual(T(1:3, 4)', [0.12 0 0.385], 'AbsTol', 1e-9);
        end
    end
end
