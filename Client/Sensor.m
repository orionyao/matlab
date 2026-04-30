classdef Sensor < handle
    % SENSOR: Represents a hardware sensor within the alarm system.
    % Optimized per Ryan's instructions to support hardware bypass.

    properties (Access = private)
        sensorID            % int: Unique identifier for the sensor
        sensorValue         % float: Current numerical value/reading
        sensorStatus        % bool: True if sensor is active
    end

    methods
        %% Constructor
        function obj = Sensor(id)
            % SENSOR Construct an instance of this class
            % Defensive check: If no ID is provided, default to 0 to avoid errors.
            if nargin > 0
                obj.sensorID = id;
            else
                obj.sensorID = 0; 
                fprintf('Warning: No ID provided for Sensor. Defaulting to ID 0.\n');
            end
            
            obj.sensorValue = 0.0;
            obj.sensorStatus = true;
            fprintf('Sensor ID %d initialized.\n', obj.sensorID);
        end

        %% Public Methods
        function data = readData(obj)
            % READDATA: Fetches data from hardware.
            % Ryan's Instruction: Bypass if no Arduino is available.
            
            % --- HARDWARE BYPASS START ---
            % Simply return a mock value for UI testing
            obj.sensorValue = 20 + rand()*5; % Generate mock temperature/reading
            data = sprintf('Sensor %d Reading: %.2f', obj.sensorID, obj.sensorValue);
            return; 
            % --- HARDWARE BYPASS END ---
        end

        function value = getValue(obj)
            % GETVALUE: Returns the most recent reading.
            value = obj.sensorValue;
        end

        function status = checkStatus(obj)
            % CHECKSTATUS: Returns the operational status.
            status = obj.sensorStatus;
        end

        function displaySensor(obj)
            % DISPLAYSENSOR: Prints info to the command window.
            fprintf('--- Sensor Report ---\n');
            fprintf('ID: %d | Status: %d | Current Value: %.2f\n', ...
                obj.sensorID, obj.sensorStatus, obj.sensorValue);
        end
    end
end