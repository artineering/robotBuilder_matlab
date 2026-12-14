classdef ValidationTest < matlab.unittest.TestCase
    %VALIDATIONTEST robot.validate() catches what ROS URDF parsers reject.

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
        function robot = twoLinkRobot()
            robot = urdf.Robot('r');
            robot.addLink('base');
            arm = robot.addLink('arm');
            arm.setInertialFromShape(1, urdf.shapes.Box([0.1 0.1 0.5]));
            robot.addJoint(urdf.joints.Revolute('j1', 'base', 'arm', -1, 1, 10, 1, 'Axis', [0 1 0]));
        end

        function found = hasIssue(issues, severity, text)
            found = false;
            for k = 1:numel(issues)
                if strcmp(issues(k).severity, severity) && ~isempty(strfind(issues(k).message, text))
                    found = true;
                    return;
                end
            end
        end
    end

    methods
        function robot = parse(testCase, body)
            % Read a robot from URDF text, so tests can feed in files that
            % the builder API would not produce.
            filename = fullfile(testCase.Folder, 'robot.urdf');
            fid = fopen(filename, 'w');
            fprintf(fid, '<?xml version="1.0"?>\n<robot name="r">\n%s\n</robot>\n', body);
            fclose(fid);
            robot = urdf.Robot.buildFromURDF(filename);
        end

        function verifyIssue(testCase, robot, severity, text)
            [isValid, issues] = robot.validate();
            testCase.verifyTrue(ValidationTest.hasIssue(issues, severity, text), ...
                sprintf('Expected a %s containing "%s".', severity, text));
            if strcmp(severity, 'error')
                testCase.verifyFalse(isValid);
            end
        end
    end

    methods (Test)
        function testValidRobot(testCase)
            [isValid, issues] = ValidationTest.twoLinkRobot().validate();
            testCase.verifyTrue(isValid);
            testCase.verifyFalse(any(strcmp({issues.severity}, 'error')));
        end

        function testEmptyRobot(testCase)
            testCase.verifyIssue(urdf.Robot('r'), 'error', 'has no links');
        end

        function testJointToMissingLink(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.addJoint(urdf.joints.Fixed('j2', 'arm', 'hand'));
            testCase.verifyIssue(robot, 'error', 'child link ''hand'', which does not exist');
        end

        function testTwoRootLinks(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.addLink('loose');
            testCase.verifyIssue(robot, 'error', 'There are 2 root links');
        end

        function testLinkWithTwoParents(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.addLink('other');
            robot.addJoint(urdf.joints.Fixed('j2', 'base', 'other'));
            robot.addJoint(urdf.joints.Fixed('j3', 'other', 'arm'));
            testCase.verifyIssue(robot, 'error', 'only one parent');
        end

        function testLoop(testCase)
            robot = urdf.Robot('r');
            robot.addLink('a');
            robot.addLink('b');
            robot.addJoint(urdf.joints.Fixed('ab', 'a', 'b'));
            robot.addJoint(urdf.joints.Fixed('ba', 'b', 'a'));
            testCase.verifyIssue(robot, 'error', 'no root link');
        end

        function testRevoluteWithoutLimit(testCase)
            robot = testCase.parse([ ...
                '<link name="a"/><link name="b"/>' ...
                '<joint name="j" type="revolute"><parent link="a"/><child link="b"/></joint>']);
            testCase.verifyIssue(robot, 'error', 'needs a <limit> with effort and velocity');
        end

        function testBadLimits(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.getJoint('j1').setLimit('lower', 2, 'upper', 1, 'effort', -1);
            testCase.verifyIssue(robot, 'error', 'lower limit above its upper limit');
            testCase.verifyIssue(robot, 'error', 'negative effort limit');
        end

        function testZeroAxisInFile(testCase)
            robot = testCase.parse([ ...
                '<link name="a"/><link name="b"/>' ...
                '<joint name="j" type="continuous"><parent link="a"/><child link="b"/><axis xyz="0 0 0"/></joint>']);
            testCase.verifyIssue(robot, 'error', 'zero axis');
        end

        function testUnknownJointTypeIsRejectedOnRead(testCase)
            % check_urdf refuses such a file too, so reading it fails early.
            testCase.verifyError(@() testCase.parse([ ...
                '<link name="a"/><link name="b"/>' ...
                '<joint name="j" type="hinge"><parent link="a"/><child link="b"/></joint>']), ...
                'urdf:Joint:invalidType');
        end

        function testUndefinedMaterial(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.getLink('arm').addVisual(urdf.shapes.Sphere(0.1), 'Material', 'gold');
            testCase.verifyIssue(robot, 'error', 'material ''gold'', which is not defined');
        end

        function testGeometryProblemsInFile(testCase)
            robot = testCase.parse([ ...
                '<link name="a"><visual><geometry><box size="1 0 1"/></geometry></visual>' ...
                '<collision><geometry/></collision></link>']);
            testCase.verifyIssue(robot, 'error', 'box whose size is not 3 positive numbers');
            testCase.verifyIssue(robot, 'error', 'exactly one shape');
        end

        function testInertialProblemsInFile(testCase)
            robot = testCase.parse([ ...
                '<link name="a"/><link name="b"><inertial><mass value="-1"/>' ...
                '<inertia ixx="1" ixy="0" ixz="0" iyy="1" iyz="0" izz="5"/></inertial></link>' ...
                '<joint name="j" type="fixed"><parent link="a"/><child link="b"/></joint>']);
            testCase.verifyIssue(robot, 'error', 'negative mass');
            testCase.verifyIssue(robot, 'warning', 'triangle inequality');
        end

        function testMovingLinkWithoutMass(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.getLink('arm').removeChild('inertial');
            [isValid, issues] = robot.validate();
            testCase.verifyTrue(isValid);   % loads in ROS, but simulates badly
            testCase.verifyTrue(ValidationTest.hasIssue(issues, 'warning', 'has no inertial'));
        end

        function testRootLinkWithInertial(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.getLink('base').setInertial(1, eye(3) * 0.01);
            testCase.verifyIssue(robot, 'warning', 'KDL');
        end

        function testTransmissionToMissingJoint(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.addTransmission(urdf.Transmission('t', 'elbow', 'motor'));
            testCase.verifyIssue(robot, 'error', 'Transmission ''t''');
        end

        function testMimicOfMissingJoint(testCase)
            robot = ValidationTest.twoLinkRobot();
            robot.getJoint('j1').setMimic('ghost');
            testCase.verifyIssue(robot, 'error', 'mimics joint ''ghost''');
        end
    end
end
