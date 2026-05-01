classdef Sensor < handle
    % SENSOR: Represents a hardware sensor within the alarm system.
    % Optimized to match UML and support hardware bypass during demos.

    properties (Access = private)
        sensorID            % int: Unique identifier for the sensor
        sensorValue         % float: Current numerical value/reading
        sensorStatus        % bool: True if sensor is active/functioning
    end

    methods
        %% Constructor
        function obj = Sensor(id)
            % SENSOR: Construct an instance of the class.
            % Includes a defensive check if no ID is provided.
            if nargin > 0
                obj.sensorID = id;
            else
                obj.sensorID = 0; 
                fprintf('Warning: No ID provided for Sensor. Defaulting to 0.\n');
            end
            
            obj.sensorValue = 0.0;
            obj.sensorStatus = true;
            fprintf('Sensor ID %d initialized.\n', obj.sensorID);
        end

        %% Public Methods
        function data = readData(obj)
            % READDATA: Fetches sensor reading.
            % Ryan's Instruction: Bypass reading from hardware if no Arduino.
            
            % --- HARDWARE BYPASS START ---
            % Simulate real sensor value fluctuations for the UI
            obj.sensorValue = 20 + rand() * 5; 
            data = sprintf('Sensor %d Reading: %.2f', obj.sensorID, obj.sensorValue);
            return; 
            % --- HARDWARE BYPASS END ---
        end

        function value = getValue(obj)
            % GETVALUE: Returns the most recent reading.
            value = obj.sensorValue;
        end

        function status = checkStatus(obj)
            % CHECKSTATUS: Returns operational status.
            status = obj.sensorStatus;
        end

        function displaySensor(obj)
            % DISPLAYSENSOR: Prints info to the MATLAB Command Window.
            fprintf('--- Sensor Report ---\n');
            fprintf('ID: %d | Status: %d | Current Value: %.2f\n', ...
                obj.sensorID, obj.sensorStatus, obj.sensorValue);
        end
    end
end