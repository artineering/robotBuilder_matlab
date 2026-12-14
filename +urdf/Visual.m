classdef Visual < urdf.LinkElement
    %VISUAL What a link looks like: a shape, where it sits in the link
    %   frame, and a material.
    %
    %   v = urdf.Visual(shape, 'Origin', origin, 'Material', material, 'Name', name)
    %
    %   'Origin'   urdf.Origin or [x y z] (default: the link frame)
    %   'Material' name of a material defined on the robot, or a urdf.Material
    %   'Name'     optional name for this visual
    %
    %   Usually created with link.addVisual(shape, ...).

    methods
        function obj = Visual(shape, varargin)
            if nargin < 1
                shape = [];
            end
            opts = urdf.util.parseOptions(struct('Origin', [], 'Material', [], 'Name', ''), varargin, 'urdf.Visual');
            obj@urdf.LinkElement('visual', shape, opts.Origin, opts.Name);
            if ~isempty(opts.Material)
                obj.setMaterial(opts.Material);
            end
        end

        function setMaterial(obj, material)
            %SETMATERIAL Use a robot material by name, or a urdf.Material.
            if ~isa(material, 'urdf.Material')
                material = urdf.Material(urdf.util.toText(material));
            end
            obj.setSingleChild(material);
        end

        function material = getMaterial(obj)
            material = obj.findChild('material');
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.Visual([], 'Name', char(node.getAttribute('name')));
            urdf.LinkElement.populateFromDOM(obj, node);
        end
    end
end
