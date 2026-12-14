classdef Gazebo < urdf.URDFTag
    %GAZEBO A <gazebo> extension block for Gazebo simulation settings.
    %   g = urdf.Gazebo()            % robot-wide block (plugins)
    %   g = urdf.Gazebo('base_link') % settings for one link or joint
    %
    %   g.addProperty('mu1', 0.8)    % writes <mu1>0.8</mu1>
    %   g.addPlugin('gz::sim::systems::DiffDrive', 'gz-sim-diff-drive-system', ...
    %       struct('left_joint', 'left_wheel_joint', 'wheel_radius', 0.06))
    %
    %   Anything else can be added with addChild(urdf.URDFTag(...)).

    methods
        function obj = Gazebo(reference)
            obj@urdf.URDFTag('gazebo');
            if nargin >= 1 && ~isempty(reference)
                obj.setAttribute('reference', reference);
            end
        end

        function ref = getReference(obj)
            ref = obj.getAttribute('reference', '');
        end

        function tag = addProperty(obj, tagName, value)
            %ADDPROPERTY Add <tagName>value</tagName>.
            tag = urdf.URDFTag(tagName);
            tag.setText(value);
            obj.addChild(tag);
        end

        function plugin = addPlugin(obj, name, filename, parameters)
            %ADDPLUGIN Add a <plugin> with one child element per field of
            %   the PARAMETERS struct.
            plugin = urdf.URDFTag('plugin');
            plugin.setAttribute('filename', filename);
            plugin.setAttribute('name', name);
            if nargin >= 4 && ~isempty(parameters)
                fields = fieldnames(parameters);
                for k = 1:numel(fields)
                    param = urdf.URDFTag(fields{k});
                    param.setText(parameters.(fields{k}));
                    plugin.addChild(param);
                end
            end
            obj.addChild(plugin);
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.Gazebo(char(node.getAttribute('reference')));
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                child = urdf.URDFTag.fromDOM(elements{k});
                child.parent = obj;
                obj.children{end + 1} = child;
            end
        end
    end
end
