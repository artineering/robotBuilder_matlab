function robotNode = readXML(filename)
%READXML Read a URDF file and return its root DOM element.
    filename = urdf.util.toText(filename);
    if ~exist(filename, 'file')
        error('urdf:util:readXML:fileNotFound', 'URDF file %s does not exist.', filename);
    end
    try
        node = xmlread(filename);
        robotNode = node.getDocumentElement();
    catch err
        error('urdf:util:readXML:parseFailed', 'Failed to read XML file %s: %s', filename, err.message);
    end
end
