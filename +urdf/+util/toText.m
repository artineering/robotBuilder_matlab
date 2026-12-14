function s = toText(value)
%TOTEXT Convert a value to the character vector stored in a URDF attribute.
%   s = urdf.util.toText(value) accepts char, string, Java strings,
%   logical and numeric values. Numbers are written with up to 15
%   significant digits and vectors are joined with single spaces, which is
%   the format URDF uses for xyz, rpy, size, rgba and similar attributes.

    if ischar(value)
        s = value;
    elseif isstring(value)
        s = char(value);
    elseif isnumeric(value) || islogical(value)
        s = urdf.util.formatNumber(value);
    elseif isjava(value)
        s = char(value);
    elseif iscell(value) && isempty(value)
        s = '';
    else
        error('urdf:util:toText:unsupportedType', ...
            'Cannot convert a value of class %s to URDF text.', class(value));
    end
    if ~isempty(s) && size(s, 1) > 1
        error('urdf:util:toText:notRow', 'Text values must be a single row of characters.');
    end
end
