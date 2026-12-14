function s = formatNumber(value)
%FORMATNUMBER Format a numeric scalar or vector the way URDF expects it.
%   s = urdf.util.formatNumber([0.1 2 -3]) returns '0.1 2 -3'. Values are
%   written with up to 15 significant digits, so they read back unchanged,
%   and negative zero is written as 0.

    value = double(value);
    if isempty(value)
        s = '';
        return;
    end
    if any(~isfinite(value(:))) || ~isreal(value)
        error('urdf:util:formatNumber:notFinite', 'URDF numbers must be real and finite.');
    end
    value = value(:)';
    value(value == 0) = 0;  % turns -0 into 0
    parts = cell(1, numel(value));
    for k = 1:numel(value)
        parts{k} = sprintf('%.15g', value(k));
    end
    s = strjoin(parts, ' ');
end
