classdef Transmission < urdf.URDFTag
    %TRANSMISSION Links a joint to an actuator for ros_control.
    %   t = urdf.Transmission(name, jointName, actuatorName, ...)
    %
    %   'Type'                default 'transmission_interface/SimpleTransmission'
    %   'HardwareInterface'   default 'hardware_interface/EffortJointInterface'
    %   'MechanicalReduction' default 1
    %
    %   ROS 2 robots usually describe this with a <ros2_control> block
    %   instead; build that from urdf.URDFTag elements if you need it.

    methods
        function obj = Transmission(name, jointName, actuatorName, varargin)
            if nargin < 1 || isempty(name)
                error('urdf:Transmission:missingName', 'A transmission needs a name.');
            end
            obj@urdf.URDFTag('transmission', name);
            if nargin < 2
                return;  % empty transmission, filled in by buildFromURDF
            end
            if nargin < 3
                error('urdf:Transmission:notEnoughInputs', 'Give a joint name and an actuator name.');
            end
            opts = urdf.util.parseOptions(struct( ...
                'Type', 'transmission_interface/SimpleTransmission', ...
                'HardwareInterface', 'hardware_interface/EffortJointInterface', ...
                'MechanicalReduction', 1), varargin, 'urdf.Transmission');

            typeTag = urdf.URDFTag('type');
            typeTag.setText(opts.Type);
            obj.addChild(typeTag);

            jointTag = urdf.URDFTag('joint', jointName);
            jointInterface = urdf.URDFTag('hardwareInterface');
            jointInterface.setText(opts.HardwareInterface);
            jointTag.addChild(jointInterface);
            obj.addChild(jointTag);

            actuatorTag = urdf.URDFTag('actuator', actuatorName);
            actuatorInterface = urdf.URDFTag('hardwareInterface');
            actuatorInterface.setText(opts.HardwareInterface);
            actuatorTag.addChild(actuatorInterface);
            reduction = urdf.URDFTag('mechanicalReduction');
            reduction.setText(opts.MechanicalReduction);
            actuatorTag.addChild(reduction);
            obj.addChild(actuatorTag);
        end

        function names = getJointNames(obj)
            joints = obj.findChildren('joint');
            names = cell(1, numel(joints));
            for k = 1:numel(joints)
                names{k} = joints{k}.getName();
            end
        end
    end

    methods (Static)
        function obj = buildFromURDF(node)
            obj = urdf.Transmission(char(node.getAttribute('name')));
            elements = urdf.util.elementChildren(node);
            for k = 1:numel(elements)
                obj.addChild(urdf.URDFTag.fromDOM(elements{k}));
            end
        end
    end
end
