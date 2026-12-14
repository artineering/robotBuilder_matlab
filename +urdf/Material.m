classdef Material < urdf.URDFTag
    %MATERIAL A named <material> with an RGBA color and/or a texture.
    %   Define materials once on the robot and refer to them by name from
    %   visuals:
    %       robot.addMaterial(urdf.Material('blue', 'Color', [0 0 0.8 1]));
    %       link.addVisual(urdf.shapes.Box([1 1 1]), 'Material', 'blue');
    %
    %   m = urdf.Material(name, 'Color', [r g b a], 'Texture', filename)
    %   Colors are in 0..1. A 3-element color gets alpha 1.

    methods
        function obj = Material(name, varargin)
            if nargin < 1
                name = '';
            end
            obj@urdf.URDFTag('material', name);
            opts = urdf.util.parseOptions(struct('Color', [], 'Texture', ''), varargin, 'urdf.Material');
            if ~isempty(opts.Color)
                obj.setColor(opts.Color);
            end
            if ~isempty(opts.Texture)
                obj.setTexture(opts.Texture);
            end
        end

        function setColor(obj, rgba)
            rgba = urdf.util.parseNumbers(rgba);
            if numel(rgba) == 3
                rgba(4) = 1;
            end
            if numel(rgba) ~= 4 || any(rgba < 0 | rgba > 1)
                error('urdf:Material:invalidColor', 'Color must be [r g b] or [r g b a] with values from 0 to 1.');
            end
            color = urdf.URDFTag('color');
            color.setAttribute('rgba', rgba);
            obj.setSingleChild(color);
        end

        function rgba = getColor(obj)
            %GETCOLOR [r g b a], or [] when the material has no color.
            rgba = [];
            color = obj.findChild('color');
            if ~isempty(color)
                rgba = color.getNumericAttribute('rgba');
            end
        end

        function setTexture(obj, filename)
            texture = urdf.URDFTag('texture');
            texture.setAttribute('filename', filename);
            obj.setSingleChild(texture);
        end

        function filename = getTexture(obj)
            filename = '';
            texture = obj.findChild('texture');
            if ~isempty(texture)
                filename = texture.getAttribute('filename', '');
            end
        end

        function flag = isReference(obj)
            %ISREFERENCE True when the material only names a material that
            %   is defined on the robot (no color and no texture of its own).
            flag = isempty(obj.findChild('color')) && isempty(obj.findChild('texture'));
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.Material(char(node.getAttribute('name')));
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                obj.setSingleChild(urdf.URDFTag.fromDOM(elements{k}));
            end
        end
    end
end
