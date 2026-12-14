classdef Axis < urdf.URDFTag
    %AXIS The <axis> of a joint: a non-zero direction [x y z] in the joint frame.
    %   a = urdf.Axis([0 0 1]) or urdf.Axis(0, 0, 1). URDF's default axis,
    %   used when a joint has no <axis>, is [1 0 0].

    methods
        function obj = Axis(x, y, z)
            obj@urdf.URDFTag('axis');
            if nargin == 0
                obj.setXYZ([1 0 0]);
            elseif nargin == 1
                obj.setXYZ(x);
            elseif nargin == 3
                obj.setXYZ([urdf.util.parseNumbers(x), urdf.util.parseNumbers(y), urdf.util.parseNumbers(z)]);
            else
                error('urdf:Axis:invalidArguments', 'Use urdf.Axis([x y z]) or urdf.Axis(x, y, z).');
            end
        end

        function setXYZ(obj, xyz)
            xyz = urdf.util.parseNumbers(xyz);
            if numel(xyz) ~= 3
                error('urdf:Axis:invalidAxis', 'An axis must have exactly 3 values.');
            end
            if norm(xyz) == 0
                error('urdf:Axis:zeroAxis', 'An axis cannot be the zero vector.');
            end
            obj.setAttribute('xyz', xyz);
        end

        function reset(obj, x, y, z)
            obj.setXYZ([x y z]);
        end

        function xyz = getXYZ(obj)
            xyz = obj.getNumericAttribute('xyz', [1 0 0]);
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            % Generic copy first, so a zero axis in a file is kept for the
            % validator to report instead of failing the whole read.
            obj = urdf.Axis();
            xyz = char(node.getAttribute('xyz'));
            if ~isempty(xyz)
                obj.setAttribute('xyz', xyz);
            end
        end
    end
end
