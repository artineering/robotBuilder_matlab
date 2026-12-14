function writeToURDFFile(robot, filename)
%WRITETOURDFFILE Write a urdf.Robot to a .urdf file.
%   urdf.util.writeToURDFFile(robot, filename) writes the XML declaration
%   followed by the serialized robot.

    filename = urdf.util.toText(filename);
    [file, msg] = fopen(filename, 'w');
    if file < 0
        error('urdf:util:writeToURDFFile:openFailed', 'Cannot open %s for writing: %s', filename, msg);
    end
    closer = onCleanup(@() fclose(file));
    fprintf(file, '<?xml version="1.0"?>\n%s\n', robot.serialize());
end
