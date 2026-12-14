classdef Mesh < urdf.URDFTag
    %MESH Mesh geometry from a file (STL or Collada .dae are the most portable).
    %   m = urdf.shapes.Mesh(filename)
    %   m = urdf.shapes.Mesh(filename, scale)   % scale: scalar or [sx sy sz]
    %
    %   For ROS and Gazebo, give FILENAME as a package URI such as
    %   'package://my_robot_description/meshes/base.stl'. MATLAB's
    %   importrobot and smimport can find such files with their MeshPath
    %   option.

    methods
        function obj = Mesh(filename, scale)
            obj@urdf.URDFTag('mesh');
            if nargin < 1
                error('urdf:shapes:Mesh:invalidArguments', 'Use urdf.shapes.Mesh(filename, scale).');
            end
            obj.setFilename(filename);
            if nargin >= 2 && ~isempty(scale)
                obj.setScale(scale);
            end
        end

        function setFilename(obj, filename)
            obj.setAttribute('filename', urdf.util.toText(filename));
        end

        function f = getFilename(obj)
            f = obj.getAttribute('filename', '');
        end

        function setScale(obj, scale)
            scale = urdf.util.parseNumbers(scale);
            if numel(scale) == 1
                scale = [scale scale scale];
            end
            if numel(scale) ~= 3
                error('urdf:shapes:Mesh:invalidScale', 'Mesh scale must be a scalar or 3 values.');
            end
            obj.setAttribute('scale', scale);
        end

        function s = getScale(obj)
            s = obj.getNumericAttribute('scale', [1 1 1]);
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.shapes.Mesh(char(node.getAttribute('filename')));
            scale = char(node.getAttribute('scale'));
            if ~isempty(scale)
                obj.setAttribute('scale', scale);
            end
        end
    end
end
