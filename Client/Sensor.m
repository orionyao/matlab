classdef Sensor < handle
    % SENSOR: Represents a hardware sensor within the alarm system.
    % This class manages individual sensor data, status, and communication
    % via the SerialReceiver as defined in the UML class diagram.

    properties (Access = private)
        serialReceiver      % Reference to the Serial object for communication
        sensorID            % int: Unique identifier for the sensor
        sensorValue         % float: Current numerical value/reading from sensor
        sensorStatus        % bool: True if sensor is active/functioning
    end

    methods
        %% Constructor
        function obj = Sensor(id)
            % SENSOR Construct an instance of this class
            % Assigns a unique ID and initializes default status.
            if nargin > 0
                obj.sensorID = id;
            else
                obj.sensorID = 0; % Default ID
            end
            
            obj.sensorValue = 0.0;
            obj.sensorStatus = true; % Default to active
            
            fprintf('Sensor ID %d initialized.\n', obj.sensorID);
        end

        %% Public Methods defined in UML
        function data = readData(obj)
            % READDATA: Fetches raw data string from the serial interface.
            % In a real scenario, this calls serialReceiver methods.
            data = "Raw Sensor Data Stream"; % Placeholder for serial logic
        end

        function value = getValue(obj)
            % GETVALUE: Returns the most recent sensor reading.
            value = obj.sensorValue;
        end

        function status = checkStatus(obj)
            % CHECKSTATUS: Returns the operational status of the sensor.
            status = obj.sensorStatus;
        end

        function displaySensor(obj)
            % DISPLAYSENSOR: Prints sensor information to the command window.
            fprintf('--- Sensor Report ---\n');
            fprintf('ID: %d | Status: %d | Current Value: %.2f\n', ...
                obj.sensorID, obj.sensorStatus, obj.sensorValue);
        end

        function pingSensor(obj)
            % PINGSENSOR: Sends a heartbeat to check if hardware is responsive.
            fprintf('Pinging Sensor %d...\n', obj.sensorID);
            % Logic to verify connection would go here.
        end
    end
end