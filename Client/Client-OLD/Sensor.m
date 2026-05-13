classdef Sensor < handle
    % SENSOR: Represents simulated hardware components for the client.
    %
    % This class supports different device types:
    %   - Sensor: intrusion sensors such as door, window, and motion sensors.
    %   - Actuator: output devices such as siren or door lock.
    %   - CCTV: camera operation status.
    %   - FaceRecognition: facial recognition operation status.
    %
    % Each component has:
    %   - ID
    %   - Name
    %   - Type
    %   - Actuation state
    %   - Operation state
    %   - Timestamp
    %
    % This supports the requirement:
    % The display shall show information about each sensor and actuator,
    % including whether actuated or not, and a record of the timestamp.

    properties
        id              % Unique component ID
        name            % Human-readable component name
        type            % "Sensor", "Actuator", "CCTV", or "FaceRecognition"
        isActuated      % True if a sensor is triggered
        isOperating     % True if the device is operating
        lastTimestamp   % Last update timestamp
    end

    methods
        function obj = Sensor(id, name, type)
            % Constructor.
            %
            % Supports both:
            %   Sensor(1)
            %   Sensor(1, "Door Sensor", "Sensor")

            if nargin < 1
                id = 1;
            end

            obj.id = id;

            if nargin < 2
                obj.name = "Sensor " + string(id);
            else
                obj.name = string(name);
            end

            if nargin < 3
                obj.type = "Sensor";
            else
                obj.type = string(type);
            end

            obj.isActuated = false;
            obj.isOperating = true;
            obj.lastTimestamp = datetime('now');
        end

        function readData(obj)
            % Simulates reading data from hardware.
            %
            % In the final hardware version, this method can be replaced
            % or extended with real Arduino / bridge communication.
            %
            % For normal intrusion sensors:
            %   Randomly simulates a small chance of actuation.
            %
            % For actuator:
            %   Shows the actuator is ready.
            %
            % For CCTV and facial recognition:
            %   Shows whether the service/device is operating.

            obj.lastTimestamp = datetime('now');

            if obj.type == "Sensor"
                % Simulate a 10 percent chance of sensor actuation.
                obj.isActuated = (rand() > 0.9);
                obj.isOperating = true;

            elseif obj.type == "Actuator"
                % Simulate actuator ready state.
                obj.isActuated = false;
                obj.isOperating = true;

            elseif obj.type == "CCTV"
                % Simulate CCTV operation.
                % Usually operational, with a small chance of being unavailable.
                obj.isActuated = false;
                obj.isOperating = (rand() > 0.05);

            elseif obj.type == "FaceRecognition"
                % Simulate facial recognition operation.
                % Usually operational, with a small chance of being unavailable.
                obj.isActuated = false;
                obj.isOperating = (rand() > 0.05);

            else
                % Unknown component type.
                obj.isActuated = false;
                obj.isOperating = false;
            end
        end

        function [msg, tripped] = getDetailedStatus(obj)
            % Returns a formatted status message and trip state.
            %
            % Output includes:
            %   - Timestamp
            %   - ID
            %   - Name
            %   - Type
            %   - Current status
            %
            % Example:
            % [18:09:55] ID 1 | Door Sensor | Sensor | NORMAL / SECURE

            ts = string(datetime(obj.lastTimestamp, 'Format', 'HH:mm:ss'));
            tripped = obj.isActuated;

            if obj.type == "Sensor"
                if obj.isActuated
                    statusStr = "ACTUATED / VIOLATION";
                else
                    statusStr = "NORMAL / SECURE";
                end

            elseif obj.type == "Actuator"
                if obj.isOperating
                    statusStr = "ACTUATOR READY";
                else
                    statusStr = "ACTUATOR OFFLINE";
                end

            elseif obj.type == "CCTV"
                if obj.isOperating
                    statusStr = "CCTV IN OPERATION";
                else
                    statusStr = "CCTV NOT IN OPERATION";
                end

            elseif obj.type == "FaceRecognition"
                if obj.isOperating
                    statusStr = "FACIAL RECOGNITION IN OPERATION";
                else
                    statusStr = "FACIAL RECOGNITION NOT IN OPERATION";
                end

            else
                statusStr = "UNKNOWN COMPONENT";
            end

            msg = sprintf("[%s] ID %d | %s | %s | %s", ...
                ts, obj.id, obj.name, obj.type, statusStr);
        end
    end
end