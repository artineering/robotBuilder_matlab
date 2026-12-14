classdef ComponentTest < matlab.unittest.TestCase
    %COMPONENTTEST Reusable parts with parameters, placed several times.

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
        function wheel = wheelComponent()
            wheel = urdf.Component('wheel');
            hub = wheel.addLink('hub');
            hub.setInertialFromShape(0.1, urdf.shapes.Cylinder(0.02, 0.02));
            tyre = wheel.addLink('tyre');
            shape = urdf.shapes.Cylinder(0.05, 0.03);
            tyre.addVisual(shape);
            tyre.addCollision(shape);
            tyre.setInertialFromShape(0.2, shape);
            wheel.addJoint(urdf.joints.Continuous('axle', 'hub', 'tyre', 'Axis', [0 0 1], ...
                'Limit', struct('effort', 2, 'velocity', 20)));
            wheel.addParameter('radius', 0.05, 'tyre.visual.geometry.cylinder.radius');
            wheel.addParameter('max_torque', 2, 'axle.limit.effort');
            wheel.setAttachPoint('hub');
        end

        function robot = chassis()
            robot = urdf.Robot('cart');
            base = robot.addLink('base');
            base.setInertialFromShape(3, urdf.shapes.Box([0.4 0.3 0.1]));
        end
    end

    methods (Test)
        function testTwoInstancesWithAttachment(testCase)
            wheel = ComponentTest.wheelComponent();
            robot = ComponentTest.chassis();
            wheel.createInstance(robot, 'left', struct(), 'AttachTo', 'base', ...
                'Origin', urdf.Origin.at([0 0.17 0], [-pi/2 0 0]));
            wheel.createInstance(robot, 'right', struct('radius', 0.07, 'max_torque', 4), 'AttachTo', 'base', ...
                'Origin', urdf.Origin.at([0 -0.17 0], [-pi/2 0 0]));

            testCase.verifyTrue(robot.hasLink('left_tyre'));
            testCase.verifyTrue(robot.hasLink('right_hub'));
            attach = robot.getJoint('left_attach_joint');
            testCase.verifyEqual(attach.getParentLink(), 'base');
            testCase.verifyEqual(attach.getChildLink(), 'left_hub');
            testCase.verifyEqual(robot.getLink('left_tyre').getVisual(1).getShape().getRadius(), 0.05);
            testCase.verifyEqual(robot.getLink('right_tyre').getVisual(1).getShape().getRadius(), 0.07);
            testCase.verifyEqual(robot.getJoint('right_axle').getLimit().effort, 4);
            testCase.verifyEqual(robot.getJoint('right_axle').getParentLink(), 'right_hub');
            testCase.verifyTrue(robot.validate());
        end

        function testComponentIsNotChanged(testCase)
            wheel = ComponentTest.wheelComponent();
            wheel.createInstance(ComponentTest.chassis(), 'w', struct('radius', 0.3));
            testCase.verifyEqual(wheel.shadowRobot.getLink('tyre').getVisual(1).getShape().getRadius(), 0.05);
            testCase.verifyTrue(wheel.shadowRobot.hasLink('tyre'));
        end

        function testUnknownParameter(testCase)
            wheel = ComponentTest.wheelComponent();
            testCase.verifyError(@() wheel.createInstance(ComponentTest.chassis(), 'w', struct('colour', 1)), ...
                'urdf:Component:unknownParameter');
        end

        function testBadParameterPath(testCase)
            wheel = ComponentTest.wheelComponent();
            wheel.addParameter('width', 0.03, 'tyre.visual.geometry.box.size');
            testCase.verifyError(@() wheel.createInstance(ComponentTest.chassis(), 'w'), ...
                'urdf:Component:invalidParameterPath');
        end

        function testReadComponentFromFile(testCase)
            filename = fullfile(testCase.Folder, 'wheel.xml');
            fid = fopen(filename, 'w');
            fprintf(fid, ['<?xml version="1.0"?>\n<robot name="wheel">\n' ...
                '  <link name="tyre"><visual><geometry><cylinder radius="0.05" length="0.03"/></geometry></visual></link>\n' ...
                '  <parameter><name>radius</name><defaultValue>0.05</defaultValue>' ...
                '<appliesTo>tyre.visual.geometry.cylinder.radius</appliesTo></parameter>\n' ...
                '  <attachPoint>tyre</attachPoint>\n</robot>\n']);
            fclose(fid);
            wheel = urdf.Component.buildFromURDF(urdf.util.readXML(filename));
            testCase.verifyEqual(wheel.attachPoint, 'tyre');
            testCase.verifyEmpty(wheel.shadowRobot.findChildren('parameter'));

            robot = ComponentTest.chassis();
            wheel.createInstance(robot, 'front', struct('radius', 0.1), 'AttachTo', 'base');
            testCase.verifyEqual(robot.getLink('front_tyre').getVisual(1).getShape().getRadius(), 0.1);
        end
    end
end
