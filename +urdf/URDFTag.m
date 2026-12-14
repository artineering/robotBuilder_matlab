classdef URDFTag < handle
    %URDFTAG Generic URDF (XML) element and base class of every URDF element.
    %   A URDFTag has a tag type (for example 'link' or 'limit'), ordered
    %   attributes, ordered child elements and optional text content. The
    %   specific element classes (urdf.Link, urdf.Joint, urdf.Visual, ...)
    %   are URDFTags that add typed constructors, setters and getters on top
    %   of these children and attributes, so the element tree is always the
    %   single source of truth for what gets written to the URDF file.
    %
    %   Any element that robotBuilder has no class for (for example a
    %   <ros2_control> block or a vendor extension) can be built from plain
    %   URDFTags, and is kept as such when a URDF file is read back.
    %
    %   Example:
    %       limit = urdf.URDFTag('limit');
    %       limit.setAttribute('effort', 10);
    %       limit.serialize()   % '<limit effort="10"/>'

    properties
        type = 'NULL'          % XML tag name
        parent = []            % parent element, empty for the root
        children = {}          % ordered cell array of child URDFTags
        attributeNames = {}    % ordered attribute names
        attributeValues = {}   % attribute values, stored as text
        text = ''              % text content, for elements like <mu1>0.5</mu1>
    end

    methods
        function obj = URDFTag(type, name)
            %URDFTAG Create an element of the given type and optional name.
            %   With no arguments the element is a NULL placeholder.
            if nargin >= 1 && ~isempty(type)
                obj.type = urdf.util.toText(type);
            end
            if nargin >= 2 && ~isempty(name)
                obj.setAttribute('name', name);
            end
        end

        %% Attributes
        function name = getName(obj)
            %GETNAME Value of the name attribute, or '' when there is none.
            name = obj.getAttribute('name', '');
        end

        function setName(obj, name)
            obj.setAttribute('name', name);
        end

        function setAttribute(obj, attrName, value)
            %SETATTRIBUTE Add or replace an attribute. Numbers are formatted
            %   as URDF text, so setAttribute('xyz', [0 0 1]) writes "0 0 1".
            attrName = urdf.util.toText(attrName);
            value = urdf.util.toText(value);
            idx = find(strcmp(obj.attributeNames, attrName), 1);
            if isempty(idx)
                obj.attributeNames{end + 1} = attrName;
                obj.attributeValues{end + 1} = value;
            else
                obj.attributeValues{idx} = value;
            end
        end

        function addAttribute(obj, attrName, value)
            %ADDATTRIBUTE Same as setAttribute. Kept for existing code.
            obj.setAttribute(attrName, value);
        end

        function addAttributes(obj, attrs)
            %ADDATTRIBUTES Set attributes from a struct array with fields
            %   name and value.
            for index = 1:numel(attrs)
                obj.setAttribute(attrs(index).name, attrs(index).value);
            end
        end

        function value = getAttribute(obj, attrName, defaultValue)
            %GETATTRIBUTE Attribute value as text. Returns DEFAULTVALUE when
            %   the attribute is missing, or raises an error if no default
            %   was given.
            idx = find(strcmp(obj.attributeNames, urdf.util.toText(attrName)), 1);
            if isempty(idx)
                if nargin < 3
                    error('urdf:URDFTag:missingAttribute', ...
                        '<%s> has no attribute ''%s''.', obj.type, urdf.util.toText(attrName));
                end
                value = defaultValue;
            else
                value = obj.attributeValues{idx};
            end
        end

        function value = getNumericAttribute(obj, attrName, defaultValue)
            %GETNUMERICATTRIBUTE Attribute value parsed as numbers. Returns
            %   DEFAULTVALUE (or []) when the attribute is missing.
            if nargin < 3
                defaultValue = [];
            end
            if obj.hasAttribute(attrName)
                value = urdf.util.parseNumbers(obj.getAttribute(attrName));
            else
                value = defaultValue;
            end
        end

        function flag = hasAttribute(obj, attrName)
            flag = ~strcmp(obj.type, 'NULL') && ...
                any(strcmp(obj.attributeNames, urdf.util.toText(attrName)));
        end

        function removeAttribute(obj, attrName)
            keep = ~strcmp(obj.attributeNames, urdf.util.toText(attrName));
            obj.attributeNames = obj.attributeNames(keep);
            obj.attributeValues = obj.attributeValues(keep);
        end

        function setText(obj, value)
            %SETTEXT Set the element's text content (numbers are formatted).
            obj.text = urdf.util.toText(value);
        end

        %% Children
        function child = addChild(obj, child)
            %ADDCHILD Append a child element. Two children of the same type
            %   cannot share a name.
            if ~isa(child, 'urdf.URDFTag')
                error('urdf:URDFTag:invalidChild', ...
                    'Children of <%s> must be urdf.URDFTag objects, not %s.', obj.type, class(child));
            end
            childName = child.getName();
            if ~isempty(childName) && ~isempty(obj.findChild(child.type, childName))
                error('urdf:URDFTag:duplicateChild', ...
                    'There is already a <%s> named ''%s'' in <%s>.', child.type, childName, obj.type);
            end
            child.parent = obj;
            obj.children{end + 1} = child;
        end

        function child = setSingleChild(obj, child, atFront)
            %SETSINGLECHILD Replace the first child of the same type as
            %   CHILD, or add CHILD if there is none (at the front when
            %   ATFRONT is true). Used for elements a parent has at most once,
            %   such as <origin>, <geometry> or <limit>.
            if nargin < 3
                atFront = false;
            end
            child.parent = obj;
            for k = 1:numel(obj.children)
                if strcmp(obj.children{k}.type, child.type)
                    obj.children{k} = child;
                    return;
                end
            end
            if atFront
                obj.children = [{child}, obj.children];
            else
                obj.children{end + 1} = child;
            end
        end

        function child = findChild(obj, type, name)
            %FINDCHILD First child with the given type (and name, if
            %   given). Returns [] when there is none. An empty TYPE matches
            %   any type.
            child = [];
            type = urdf.util.toText(type);
            for k = 1:numel(obj.children)
                candidate = obj.children{k};
                if ~isempty(type) && ~strcmp(candidate.type, type)
                    continue;
                end
                if nargin >= 3 && ~strcmp(candidate.getName(), urdf.util.toText(name))
                    continue;
                end
                child = candidate;
                return;
            end
        end

        function found = findChildren(obj, type)
            %FINDCHILDREN All children of the given type, as a cell array.
            type = urdf.util.toText(type);
            found = {};
            for k = 1:numel(obj.children)
                if strcmp(obj.children{k}.type, type)
                    found{end + 1} = obj.children{k}; %#ok<AGROW>
                end
            end
        end

        function child = getOrAddChild(obj, type, atFront)
            %GETORADDCHILD First child of TYPE, adding an empty one if needed.
            if nargin < 3
                atFront = false;
            end
            child = obj.findChild(type);
            if isempty(child)
                child = obj.setSingleChild(urdf.URDFTag(type), atFront);
            end
        end

        function removed = removeChild(obj, type, name)
            %REMOVECHILD Remove children of TYPE (only the one called NAME
            %   when a name is given). Returns the number removed.
            type = urdf.util.toText(type);
            keep = true(1, numel(obj.children));
            for k = 1:numel(obj.children)
                candidate = obj.children{k};
                if strcmp(candidate.type, type) && ...
                        (nargin < 3 || strcmp(candidate.getName(), urdf.util.toText(name)))
                    keep(k) = false;
                end
            end
            removed = sum(~keep);
            obj.children = obj.children(keep);
        end

        function clearChildren(obj)
            obj.children = {};
        end

        %% Paths
        function child = findChildByKey(obj, key)
            %FINDCHILDBYKEY Child whose name is KEY, otherwise the first
            %   child whose type is KEY. Returns [] if neither exists.
            child = [];
            for k = 1:numel(obj.children)
                if strcmp(obj.children{k}.getName(), key)
                    child = obj.children{k};
                    return;
                end
            end
            child = obj.findChild(key);
        end

        function [node, attrName] = resolvePath(obj, path)
            %RESOLVEPATH Follow a dotted path such as
            %   'base.visual.geometry.cylinder.radius' from this element.
            %   Every part but the last names a child (by name first, then
            %   by type). The last part is returned as ATTRNAME. NODE is []
            %   if the path does not lead anywhere.
            parts = strsplit(urdf.util.toText(path), '.');
            node = obj;
            attrName = parts{end};
            for k = 1:(numel(parts) - 1)
                node = node.findChildByKey(parts{k});
                if isempty(node)
                    return;
                end
            end
        end

        %% Output
        function xml = serialize(obj, level)
            %SERIALIZE XML text of this element and its children, indented
            %   by two spaces per LEVEL.
            if nargin < 2
                level = 0;
            end
            indent = repmat('  ', 1, level);
            xml = [indent '<' obj.type];
            for k = 1:numel(obj.attributeNames)
                xml = [xml ' ' obj.attributeNames{k} '="' ...
                    urdf.util.escapeXML(obj.attributeValues{k}) '"']; %#ok<AGROW>
            end
            if isempty(obj.children)
                if isempty(obj.text)
                    xml = [xml '/>'];
                else
                    xml = [xml '>' urdf.util.escapeXML(obj.text) '</' obj.type '>'];
                end
                return;
            end
            lines = cell(1, numel(obj.children));
            for k = 1:numel(obj.children)
                lines{k} = obj.children{k}.serialize(level + 1);
            end
            if ~isempty(obj.text)
                lines = [{[indent '  ' urdf.util.escapeXML(obj.text)]}, lines];
            end
            xml = [xml '>' char(10) strjoin(lines, char(10)) char(10) indent '</' obj.type '>'];
        end
    end

    methods (Static)
        function obj = fromDOM(node)
            %FROMDOM Build a generic URDFTag tree from a DOM element, keeping
            %   every attribute, child element and text content.
            obj = urdf.URDFTag(char(node.getNodeName()));
            urdf.URDFTag.copyDOMAttributes(node, obj);
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                % Appended directly: unknown elements are kept as written,
                % even if they repeat a name.
                child = urdf.URDFTag.fromDOM(elements{k});
                child.parent = obj;
                obj.children{end + 1} = child;
            end
            obj.text = urdf.URDFTag.domText(node);
        end

        function copyDOMAttributes(node, obj)
            %COPYDOMATTRIBUTES Copy all attributes of a DOM element.
            attrs = node.getAttributes();
            for i = 0:(attrs.getLength() - 1)
                attr = attrs.item(i);
                obj.setAttribute(char(attr.getName()), char(attr.getValue()));
            end
        end

        function value = domText(node)
            %DOMTEXT Trimmed text content directly inside a DOM element.
            value = '';
            kids = node.getChildNodes();
            for i = 0:(kids.getLength() - 1)
                kid = kids.item(i);
                nodeType = kid.getNodeType();
                if nodeType == 3 || nodeType == 4  % TEXT_NODE, CDATA_SECTION_NODE
                    value = [value char(kid.getNodeValue())]; %#ok<AGROW>
                end
            end
            value = strtrim(value);
        end
    end
end
