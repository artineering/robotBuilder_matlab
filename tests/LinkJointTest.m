classdef LinkJointTest < matlab.unittest.TestCase
    %LINKJOINTTEST Links with visual, collision and inertial; every joint type.

    methods (TestClassSetup)
        function addRepoToPath(testCase)
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(fileparts(mfilename('fullpath')), '..')));
        end
    end

    methods (Test)
        function testNewLinkIsEmpty(testCase)
            % URDF needs no visual or collision, so none are added by default.
            link = urdf.Link('base');
            testCase.verifyEqual(link.serialize(), '<link name="base"/>');
            testCase.verifyError(@() urdf.Link(''), 'urdf:Link:missingName');
        end

        function testDetailedLink(testCase)
            link = urdf.Link('wheel');
            shape = urdf.shapes.Cylinder(0.06, 0.04);
            link.addVisual(shape, 'Origin', urdf.Origin.at([0 0 0], [pi/2 0 0]), 'Material', 'black');
            link.addCollision(shape);
            link.setInertialFromShape(0.3, shape);

            types = cellfun(@(c) c.type, link.children, 'UniformOutput', false);
            testCase.verifyEqual(types, {'inertial', 'visual', 'collision'});
            testCase.verifyEqual(link.getInertial().getMass(), 0.3);
            testCase.verifyEqual(link.getVisual(1).getMaterial().getName(), 'black');
            testCase.verifyEqual(link.getVisual(1).getOrigin().getRPY(), [pi/2 0 0], 'AbsTol', 1e-14);
            testCase.verifyClass(link.getCollision(1).getShape(), 'urdf.shapes.Cylinder');
        end

        function testSeveralVisuals(testCase)
            link = urdf.Link('body');
            link.addVisual(urdf.shapes.Box([1 1 1]), 'Name', 'block');
            link.addVisual(urdf.shapes.Sphere(0.5), 'Origin', [0 0 1], 'Name', 'dome');
            testCase.verifyNumElements(link.getVisuals(), 2);
            testCase.verifyEqual(link.getVisual(2).getOrigin().getXYZ(), [0 0 1]);
        end

        function testLegacySetOriginGivesEachElementItsOwnCopy(testCase)
            link = urdf.Link('body');
            link.addVisual(urdf.shapes.Box([1 1 1]));
            link.addCollision(urdf.shapes.Box([1 1 1]));
            link.setOrigin(0, 0, 0, 1, 2, 3);
            link.getVisual(1).getOrigin().setX(9);
            testCase.verifyEqual(link.getCollision(1).getOrigin().getXYZ(), [1 2 3]);
        end

        function testRevolute(testCase)
            joint = urdf.joints.Revolute('pan', 'mast', 'head', -1, 1, 1.5, 2, ...
                'Origin', [0 0 0.1], 'Axis', [0 0 1], ...
                'Dynamics', struct('damping', 0.05, 'friction', 0.01));
            testCase.verifyEqual(joint.getType(), 'revolute');
            testCase.verifyEqual(joint.getParentLink(), 'mast');
            testCase.verifyEqual(joint.getChildLink(), 'head');
            testCase.verifyEqual(joint.getAxis(), [0 0 1]);
            testCase.verifyEqual(joint.getLimit(), struct('lower', -1, 'upper', 1, 'effort', 1.5, 'velocity', 2));
            testCase.verifyEqual(joint.getDynamics(), struct('damping', 0.05, 'friction', 0.01));
            xml = joint.serialize();
            testCase.verifySubstring(xml, '<joint name="pan" type="revolute">');
            testCase.verifySubstring(xml, '<origin xyz="0 0 0.1" rpy="0 0 0"/>');
            testCase.verifySubstring(xml, '<limit lower="-1" upper="1" effort="1.5" velocity="2"/>');
        end

        function testElementOrderInJoint(testCase)
            joint = urdf.joints.Revolute('j', 'a', 'b', -1, 1, 1, 1, 'Origin', [1 0 0], 'Axis', [0 1 0]);
            types = cellfun(@(c) c.type, joint.children, 'UniformOutput', false);
            testCase.verifyEqual(types(1:4), {'origin', 'parent', 'child', 'axis'});
        end

        function testLegacyRevoluteSetters(testCase)
            % The old API wrote these values onto <joint>; they now go to <limit>.
            joint = urdf.joints.Revolute('j', 'a', 'b', 0, 1, 1, 1);
            joint.setLimits(-2, 2);
            joint.setEffort(10);
            joint.setVelocity(3);
            testCase.verifyEqual(joint.getLimit(), struct('lower', -2, 'upper', 2, 'effort', 10, 'velocity', 3));
            testCase.verifyFalse(joint.hasAttribute('effort'));
        end

        function testLegacyAxisArgument(testCase)
            joint = urdf.joints.Revolute('j', 'a', 'b', 0, 1, 1, 1, [0 1 0]);
            testCase.verifyEqual(joint.getAxis(), [0 1 0]);
        end

        function testPrismaticWithSafetyAndCalibration(testCase)
            joint = urdf.joints.Prismatic('lift', 'base', 'carriage', 0, 0.5, 100, 0.2, 'Axis', [0 0 1]);
            joint.setSafetyController(0.01, 0.49, 50, 10);
            joint.setCalibration(0.25);
            testCase.verifyEqual(joint.getSafetyController().k_velocity, 10);
            testCase.verifySubstring(joint.serialize(), '<calibration rising="0.25"/>');
        end

        function testContinuousFixedFloatingPlanar(testCase)
            wheel = urdf.joints.Continuous('w', 'base', 'wheel', 'Axis', [0 1 0], ...
                'Limit', struct('effort', 2, 'velocity', 20));
            testCase.verifyEqual(wheel.getLimit().effort, 2);
            testCase.verifyEmpty(wheel.getLimit().lower);
            testCase.verifyEqual(urdf.joints.Fixed('f', 'a', 'b').getType(), 'fixed');
            testCase.verifyEqual(urdf.joints.Floating('f', 'a', 'b').getType(), 'floating');
            testCase.verifyEqual(urdf.joints.Planar('p', 'a', 'b', 'Axis', [0 0 1]).getType(), 'planar');
        end

        function testMimic(testCase)
            finger = urdf.joints.Revolute('right_finger', 'palm', 'right', 0, 1, 1, 1, ...
                'Mimic', struct('joint', 'left_finger', 'multiplier', -1, 'offset', 0));
            mimic = finger.getMimic();
            testCase.verifyEqual(mimic.joint, 'left_finger');
            testCase.verifyEqual(mimic.multiplier, -1);
        end

        function testInvalidJointInputs(testCase)
            testCase.verifyError(@() urdf.Joint('j', 'hinge', 'a', 'b'), 'urdf:Joint:invalidType');
            testCase.verifyError(@() urdf.joints.Fixed('j', 'a', 'b', 'Origni', [0 0 0]), 'urdf:util:parseOptions:unknownOption');
            testCase.verifyError(@() urdf.joints.Continuous('j', 'a', 'b', 'Dynamics', struct('damp', 1)), 'urdf:Joint:unknownField');
        end
    end
end
