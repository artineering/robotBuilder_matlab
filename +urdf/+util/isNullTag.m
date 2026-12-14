function flag = isNullTag(tag)
%ISNULLTAG True when TAG is empty or a placeholder URDFTag with no type.
    flag = isempty(tag) || ~isa(tag, 'urdf.URDFTag') || strcmp(tag.type, 'NULL');
end
