function I = inertiaOf(shape, mass)
%INERTIAOF Inertia tensor of a solid primitive about its own center.
%   I = urdf.util.inertiaOf(shape, mass) returns the 3x3 inertia tensor,
%   in kg*m^2, of a solid urdf.shapes.Box, Cylinder or Sphere with uniform
%   density, expressed in the shape's own frame. URDF cylinders are
%   aligned with their local z axis.

    if ~(isnumeric(mass) && isscalar(mass) && mass >= 0)
        error('urdf:util:inertiaOf:invalidMass', 'Mass must be a non-negative scalar.');
    end
    switch shape.type
        case 'box'
            s = urdf.util.parseNumbers(shape.getAttribute('size'));
            I = mass / 12 * diag([s(2)^2 + s(3)^2, s(1)^2 + s(3)^2, s(1)^2 + s(2)^2]);
        case 'cylinder'
            r = urdf.util.parseNumbers(shape.getAttribute('radius'));
            l = urdf.util.parseNumbers(shape.getAttribute('length'));
            ixx = mass / 12 * (3 * r^2 + l^2);
            I = diag([ixx, ixx, mass * r^2 / 2]);
        case 'sphere'
            r = urdf.util.parseNumbers(shape.getAttribute('radius'));
            I = 2 / 5 * mass * r^2 * eye(3);
        otherwise
            error('urdf:util:inertiaOf:unsupportedShape', ...
                'Cannot compute inertia for a <%s>; give the inertia tensor directly.', shape.type);
    end
end
