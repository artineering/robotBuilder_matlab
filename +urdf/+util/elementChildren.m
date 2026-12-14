function elements = elementChildren(node)
%ELEMENTCHILDREN Return the element children of a DOM node as a cell array.
%   Text, comment and whitespace nodes are skipped.

    elements = {};
    kids = node.getChildNodes();
    for i = 0:(kids.getLength() - 1)
        kid = kids.item(i);
        if kid.getNodeType() == 1  % ELEMENT_NODE
            elements{end + 1} = kid; %#ok<AGROW>
        end
    end
end
