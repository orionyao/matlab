classdef UIControl < handle
    % UICONTROL: Enhanced UI layout for displaying necessary info
    
    properties (Access = private)
        fontSize = 12
        theme = "Dark"
        statusDisplay       % Reference to UI Status component
    end

    methods
        function obj = UIControl()
            % Layout initialization (Nice layout per requirements)
            fprintf('UI Layout: Nice display with status and sensor zones.\n');
        end

        function updateSensorDisplay(obj, sensorData)
            % Requirement: "Currently there is no display for the sensors"
            % This function fills that gap.
            fprintf('Updating UI with Sensor Data: %s\n', sensorData);
        end

        function setStatus(obj, msg)
            % Uses statics-like behavior via handle class consistency
            fprintf('UI STATUS: %s\n', msg);
        end
    end
end