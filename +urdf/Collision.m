classdef Collision < urdf.LinkElement
    %COLLISION The shape used for contact and collision checking.
    %   Often a simpler shape than the visual (a box instead of a mesh).
    %
    %   c = urdf.Collision(shape, 'Origin', origin, 'Name', name)
    %
    %   Usually created with link.addCollision(shape, ...).

    methods
        function obj = Collision(shape, varargin)
            if nargin < 1
                shape = [];
            end
            opts = urdf.util.parseOptions(struct('Origin', [], 'Name', ''), varargin, 'urdf.Collision');
            obj@urdf.LinkElement('collision', shape, opts.Origin, opts.Name);
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.Collision([], 'Name', char(node.getAttribute('name')));
            urdf.LinkElement.populateFromDOM(obj, node);
        end
    end
end
