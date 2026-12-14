classdef ExampleRobotTest < matlab.unittest.TestCase
    %EXAMPLEROBOTTEST The example robots build and match their checked-in
    %   URDF files: the rover is valid, and the bad arm has exactly the
    %   mistakes it was built with.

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
    
        function testBadArmHasItsMistakes(testCase)
            robot = buildBadArmRobot();
            [isValid, issues] = robot.validate();
            testCase.verifyFalse(isValid);
            errors = {issues(strcmp({issues.severity}, 'error')).message};
            warnings = {issues(strcmp({issues.severity}, 'warning')).message};
            testCase.verifyNumElements(errors, 2);
            testCase.verifyNumElements(warnings, 2);
            testCase.verifyTrue(any(contains(errors, 'shoulder_pitch_joint') & contains(errors, 'lower limit above')));
            testCase.verifyTrue(any(contains(errors, 'elbow_transmission') & contains(errors, '''elbow''')));
            testCase.verifyTrue(any(contains(warnings, 'base_link') & contains(warnings, 'root link')));
            testCase.verifyTrue(any(contains(warnings, 'wrist_link') & contains(warnings, 'no inertial')));
            testCase.verifyEqual(robot.getRootLink().getName(), 'base_link');
        end

        function testBadArmMatchesCheckedInURDF(testCase)
            % write() does not validate, so the invalid robot can still be
            % written. If this fails after an intended change, regenerate with
            %   buildBadArmRobot().write(fullfile('examples', 'werobot_bad_arm.urdf'))
            generated = fullfile(testCase.Folder, 'werobot_bad_arm.urdf');
            buildBadArmRobot().write(generated);
            expected = fileread(fullfile(testCase.ExamplesFolder, 'werobot_bad_arm.urdf'));
            testCase.verifyEqual(strrep(fileread(generated), char(13), ''), strrep(expected, char(13), ''));
        end
    end
end
