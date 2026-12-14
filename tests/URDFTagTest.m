classdef URDFTagTest < matlab.unittest.TestCase
    %URDFTAGTEST Generic element behaviour: attributes, children, output.

    methods (TestClassSetup)
        function addRepoToPath(testCase)
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(fileparts(mfilename('fullpath')), '..')));
        end
    end

    methods (Test)
        function testNumbersAreWrittenAsNumbers(testCase)
            tag = urdf.URDFTag('box');
            tag.setAttribute('size', [0.1 2 -0]);
            testCase.verifyEqual(tag.getAttribute('size'), '0.1 2 0');
            testCase.verifyEqual(tag.getNumericAttribute('size'), [0.1 2 0]);
        end

        function testFullPrecisionIsKept(testCase)
            tag = urdf.URDFTag('mass');
            tag.setAttribute('value', pi);
            testCase.verifyEqual(tag.getNumericAttribute('value'), pi, 'AbsTol', 1e-14);
        end

        function testNonFiniteNumbersAreRejected(testCase)
            tag = urdf.URDFTag('mass');
            testCase.verifyError(@() tag.setAttribute('value', NaN), 'urdf:util:formatNumber:notFinite');
        end

        function testMissingAttribute(testCase)
            tag = urdf.URDFTag('link', 'a');
            testCase.verifyEqual(tag.getAttribute('missing', 'fallback'), 'fallback');
            testCase.verifyError(@() tag.getAttribute('missing'), 'urdf:URDFTag:missingAttribute');
            testCase.verifyFalse(tag.hasAttribute('missing'));
        end

        function testSerializeEscapesAndIndents(testCase)
            robot = urdf.URDFTag('robot', 'a&b');
            link = robot.addChild(urdf.URDFTag('link', 'base'));
            link.addChild(urdf.URDFTag('note')).setText('1 < 2');
            xml = robot.serialize();
            testCase.verifySubstring(xml, '<robot name="a&amp;b">');
            testCase.verifySubstring(xml, [char(10) '  <link name="base">']);
            testCase.verifySubstring(xml, '<note>1 &lt; 2</note>');
            testCase.verifySubstring(xml, '</robot>');
        end

        function testEmptyElementIsSelfClosing(testCase)
            tag = urdf.URDFTag('link', 'base');
            testCase.verifyEqual(tag.serialize(), '<link name="base"/>');
        end

        function testDuplicateChildIsRejected(testCase)
            robot = urdf.URDFTag('robot', 'r');
            robot.addChild(urdf.URDFTag('link', 'a'));
            testCase.verifyError(@() robot.addChild(urdf.URDFTag('link', 'a')), 'urdf:URDFTag:duplicateChild');
            robot.addChild(urdf.URDFTag('joint', 'a'));   % same name, other type is fine
            testCase.verifyNumElements(robot.children, 2);
        end

        function testChildrenKeepTheirOrder(testCase)
            robot = urdf.URDFTag('robot', 'r');
            names = {'c', 'a', 'b'};
            for k = 1:numel(names)
                robot.addChild(urdf.URDFTag('link', names{k}));
            end
            found = robot.findChildren('link');
            testCase.verifyEqual(cellfun(@(c) c.getName(), found, 'UniformOutput', false), names);
        end

        function testFindAndRemoveChild(testCase)
            robot = urdf.URDFTag('robot', 'r');
            robot.addChild(urdf.URDFTag('link', 'a'));
            testCase.verifyNotEmpty(robot.findChild('link', 'a'));
            testCase.verifyEmpty(robot.findChild('link', 'b'));
            testCase.verifyEqual(robot.removeChild('link', 'a'), 1);
            testCase.verifyEmpty(robot.children);
        end

        function testResolvePath(testCase)
            robot = urdf.Robot('r');
            link = robot.addLink('wheel');
            link.addVisual(urdf.shapes.Cylinder(0.1, 0.05));
            [node, attrName] = robot.resolvePath('wheel.visual.geometry.cylinder.radius');
            testCase.verifyEqual(node.type, 'cylinder');
            testCase.verifyEqual(attrName, 'radius');
        end

        function testFindNodeFromRobotRoot(testCase)
            robot = urdf.Robot('r');
            robot.addLink('base').addVisual(urdf.shapes.Box([1 1 1]));
            node = urdf.util.findNodeFromRobotRoot(robot, 'r.base.visual.geometry.box');
            testCase.verifyEqual(node.type, 'box');
            missing = urdf.util.findNodeFromRobotRoot(robot, 'r.nothing.here');
            testCase.verifyTrue(urdf.util.isNullTag(missing));
        end

        function testFindNodesByPattern(testCase)
            robot = urdf.Robot('r');
            robot.addLink('left_wheel');
            robot.addLink('right_wheel');
            robot.addLink('base');
            found = urdf.util.findNodesByPattern(robot, '*_wheel');
            testCase.verifyNumElements(found, 2);
            found = urdf.util.findNodesByPattern(robot, 'wheel');
            testCase.verifyEmpty(found);
            options = struct('regularExpression', true, 'typeFilter', 'link');
            found = urdf.util.findNodesByPattern(robot, '^(left|base)', options);
            testCase.verifyNumElements(found, 2);
        end
    end
end
