function nodes = findNodesByPattern(rootNode, pattern, options)
%FINDNODESBYPATTERN Find all elements whose names match a pattern.
%
%   nodes = urdf.util.findNodesByPattern(rootNode, pattern)
%   nodes = urdf.util.findNodesByPattern(rootNode, pattern, options)
%
%   PATTERN may use the wildcards * and ?. OPTIONS is a struct with:
%     .recursive         search below direct children (default true)
%     .caseSensitive     default false
%     .regularExpression treat PATTERN as a regular expression (default false)
%     .typeFilter        only elements of this tag type, e.g. 'link' (default '')
%     .maxDepth          maximum depth to search (default inf)
%
%   Returns a cell array of matching urdf.URDFTag objects. Elements without
%   a name never match.

    if ~isa(rootNode, 'urdf.URDFTag')
        error('urdf:util:findNodesByPattern:invalidRoot', 'rootNode must be a urdf.URDFTag.');
    end
    pattern = urdf.util.toText(pattern);
    if nargin < 3
        options = struct();
    end
    defaults = struct('recursive', true, 'caseSensitive', false, ...
        'regularExpression', false, 'typeFilter', '', 'maxDepth', inf);
    names = fieldnames(defaults);
    for k = 1:numel(names)
        if ~isfield(options, names{k})
            options.(names{k}) = defaults.(names{k});
        end
    end

    if ~options.regularExpression
        pattern = regexptranslate('escape', pattern);
        pattern = strrep(pattern, '\*', '.*');
        pattern = strrep(pattern, '\?', '.');
        pattern = ['^' pattern '$'];
    end
    if options.caseSensitive
        flags = {'once'};
    else
        flags = {'once', 'ignorecase'};
    end
    nodes = searchNodes(rootNode, pattern, flags, options, 1, {});
end

function nodes = searchNodes(node, pattern, flags, options, depth, nodes)
    if matchesPattern(node, pattern, flags, options)
        nodes{end + 1} = node;
    end
    if depth >= options.maxDepth || (~options.recursive && depth > 1)
        return;
    end
    for k = 1:numel(node.children)
        nodes = searchNodes(node.children{k}, pattern, flags, options, depth + 1, nodes);
    end
end

function matches = matchesPattern(node, pattern, flags, options)
    if ~isempty(options.typeFilter) && ~strcmp(node.type, options.typeFilter)
        matches = false;
        return;
    end
    name = node.getName();
    matches = ~isempty(name) && ~isempty(regexp(name, pattern, flags{:}));
end
