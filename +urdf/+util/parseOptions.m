function opts = parseOptions(defaults, args, callerName)
%PARSEOPTIONS Parse name-value arguments into a struct of defaults.
%   opts = urdf.util.parseOptions(defaults, args, callerName) fills the
%   fields of the struct DEFAULTS from the name-value pairs in the cell
%   array ARGS. Names are matched without regard to case. Unknown names
%   raise an error that lists the valid ones.

    if nargin < 3
        callerName = 'urdf';
    end
    opts = defaults;
    if mod(numel(args), 2) ~= 0
        error('urdf:util:parseOptions:oddArguments', ...
            '%s: name-value arguments must come in pairs.', callerName);
    end
    names = fieldnames(defaults);
    for k = 1:2:numel(args)
        key = args{k};
        if isstring(key)
            key = char(key);
        end
        if ~ischar(key)
            error('urdf:util:parseOptions:invalidName', ...
                '%s: expected an option name at argument %d.', callerName, k);
        end
        idx = find(strcmpi(names, key), 1);
        if isempty(idx)
            error('urdf:util:parseOptions:unknownOption', ...
                '%s: unknown option ''%s''. Valid options are: %s.', ...
                callerName, key, strjoin(names', ', '));
        end
        opts.(names{idx}) = args{k + 1};
    end
end
