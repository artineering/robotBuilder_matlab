function v = parseNumbers(text)
%PARSENUMBERS Read a space-separated list of numbers from URDF text.
%   v = urdf.util.parseNumbers('0 0.5 1') returns [0 0.5 1]. Numeric input
%   is returned unchanged as a row vector. Text that is not a list of
%   numbers raises an error.

    if isnumeric(text) || islogical(text)
        v = double(text(:)');
        return;
    end
    text = strtrim(urdf.util.toText(text));
    if isempty(text)
        v = [];
        return;
    end
    [v, count, errmsg] = sscanf(text, '%f');
    if ~isempty(errmsg) || count == 0
        error('urdf:util:parseNumbers:invalidText', 'Expected a list of numbers but found ''%s''.', text);
    end
    v = v(:)';
end
