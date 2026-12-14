classdef ShapesAndPartsTest < matlab.unittest.TestCase
    %SHAPESANDPARTSTEST Shapes, origins, axes, materials and inertials.

    methods (TestClassSetup)
        function addRepoToPath(testCase)
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(fileparts(mfilename('fullpath')), '..')));
        end
    end

    methods (Test)
        function testBox(testCase)
            box = urdf.shapes.Box([0.4 0.3 0.1]);
            testCase.verifyEqual(box.serialize(), '<box size="0.4 0.3 0.1"/>');
            testCase.verifyEqual(urdf.shapes.Box(0.4, 0.3, 0.1).getSize(), [0.4 0.3 0.1]);
            testCase.verifyError(@() urdf.shapes.Box([1 -1 1]), 'urdf:shapes:Box:invalidSize');
        end

        function testCylinderAndSphere(testCase)
            testCase.verifyEqual(urdf.shapes.Cylinder(0.06, 0.04).serialize(), '<cylinder radius="0.06" length="0.04"/>');
            testCase.verifyEqual(urdf.shapes.Sphere(0.025).serialize(), '<sphere radius="0.025"/>');
            testCase.verifyError(@() urdf.shapes.Cylinder(0, 1), 'urdf:shapes:Cylinder:invalidValue');
            testCase.verifyError(@() urdf.shapes.Sphere(-1), 'urdf:shapes:Sphere:invalidValue');
        end

        function testMesh(testCase)
            mesh = urdf.shapes.Mesh('package://pkg/meshes/part.stl', 0.001);
            testCase.verifyEqual(mesh.getScale(), [0.001 0.001 0.001]);
            testCase.verifyEqual(mesh.serialize(), '<mesh filename="package://pkg/meshes/part.stl" scale="0.001 0.001 0.001"/>');
            testCase.verifyEqual(urdf.shapes.Mesh('a.dae').getScale(), [1 1 1]);
        end

        function testInertiaFormulas(testCase)
            I = urdf.shapes.Box([1 2 3]).inertia(12);
            testCase.verifyEqual(diag(I)', [4 + 9, 1 + 9, 1 + 4], 'AbsTol', 1e-12);
            I = urdf.shapes.Cylinder(1, 2).inertia(12);
            testCase.verifyEqual(diag(I)', [12 * (3 + 4) / 12, 12 * (3 + 4) / 12, 6], 'AbsTol', 1e-12);
            I = urdf.shapes.Sphere(1).inertia(5);
            testCase.verifyEqual(diag(I)', [2 2 2], 'AbsTol', 1e-12);
            testCase.verifyError(@() urdf.util.inertiaOf(urdf.shapes.Mesh('a.stl'), 1), 'urdf:util:inertiaOf:unsupportedShape');
        end

        function testOriginDefaultsAndOrder(testCase)
            origin = urdf.Origin();
            testCase.verifyEqual(origin.serialize(), '<origin xyz="0 0 0" rpy="0 0 0"/>');
            origin = urdf.Origin.at([1 2 3], [0 0 pi/2]);
            testCase.verifyEqual(origin.getXYZ(), [1 2 3]);
            testCase.verifyEqual(origin.getRPY(), [0 0 pi/2], 'AbsTol', 1e-14);
        end

        function testOriginLegacyArguments(testCase)
            % The old Origin(roll, pitch, yaw, x, y, z) call still works.
            origin = urdf.Origin(0.1, 0.2, 0.3, 1, 2, 3);
            testCase.verifyEqual(origin.getXYZ(), [1 2 3]);
            testCase.verifyEqual(origin.getRPY(), [0.1 0.2 0.3], 'AbsTol', 1e-14);
            origin.setZ(5);
            testCase.verifyEqual(origin.getXYZ(), [1 2 5]);
        end

        function testOriginTransform(testCase)
            T = urdf.Origin.at([1 0 0], [0 0 pi/2]).getTransform();
            testCase.verifyEqual(T * [1; 0; 0; 1], [1; 1; 0; 1], 'AbsTol', 1e-12);
        end

        function testAxis(testCase)
            axis = urdf.Axis([0 0 1]);
            testCase.verifyEqual(axis.serialize(), '<axis xyz="0 0 1"/>');
            testCase.verifyEqual(urdf.Axis().getXYZ(), [1 0 0]);
            testCase.verifyError(@() urdf.Axis([0 0 0]), 'urdf:Axis:zeroAxis');
        end

        function testMaterial(testCase)
            material = urdf.Material('red', 'Color', [1 0 0]);
            testCase.verifyEqual(material.getColor(), [1 0 0 1]);
            testCase.verifyFalse(material.isReference());
            testCase.verifyTrue(urdf.Material('red').isReference());
            testCase.verifyError(@() urdf.Material('bad', 'Color', [2 0 0]), 'urdf:Material:invalidColor');
            textured = urdf.Material('wood', 'Texture', 'package://pkg/wood.png');
            testCase.verifyEqual(textured.getTexture(), 'package://pkg/wood.png');
        end

        function testInertial(testCase)
            inertial = urdf.Inertial(2, diag([1 2 3]), [0 0 0.1]);
            xml = inertial.serialize();
            testCase.verifySubstring(xml, '<origin xyz="0 0 0.1" rpy="0 0 0"/>');
            testCase.verifySubstring(xml, '<mass value="2"/>');
            testCase.verifySubstring(xml, 'ixx="1" ixy="0" ixz="0" iyy="2" iyz="0" izz="3"');
            testCase.verifyEqual(inertial.getInertia(), diag([1 2 3]));
            testCase.verifyError(@() urdf.Inertial(-1, eye(3)), 'urdf:Inertial:invalidMass');
            testCase.verifyError(@() urdf.Inertial(1, [1 1 0; 0 1 0; 0 0 1]), 'urdf:Inertial:asymmetricInertia');
        end
    end
end
