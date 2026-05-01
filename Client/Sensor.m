classdef Sensor < handle
    % SENSOR: Represents hardware intrusion sensors, actuators,
    % CCTV and facial recognition operation status.

    properties
        id              % Unique Sensor ID
        name            % Human readable name
        type            % "Sensor", "Actuator", "CCTV", "FaceRecognition"
        isActuated      % Logical state indicating if triggered
        isOperating     % Logical state indicating if component is running
        lastTimestamp   % Last updated timestamp
    end

    methods
        function obj = Sensor(id, name, type)
            % Constructor supports both old and new usage:
            % Old usage: Sensor(1)
            % New usage: Sensor(1, "Door Sensor", "Sensor")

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
            % Simulation of detection / operation logic.
            %
            % For real hardware later:
            % replace this function with Arduino / serial / TCP readings.

            obj.lastTimestamp = datetime('now');

            if obj.type == "Sensor"
                % 10% trip probability for intrusion sensors
                obj.isActuated = (rand() > 0.9);
                obj.isOperating = true;

            elseif obj.type == "Actuator"
                % Actuator is normally operating.
                % Example: siren, alarm light, door lock
                obj.isActuated = false;
                obj.isOperating = true;

            elseif obj.type == "CCTV"
                % Simulate CCTV operation.
                % Usually true, small chance of failure.
                obj.isActuated = false;
                obj.isOperating = (rand() > 0.05);

            elseif obj.type == "FaceRecognition"
                % Simulate facial recognition service operation.
                % Usually true, small chance of failure.
                obj.isActuated = false;
                obj.isOperating = (rand() > 0.05);

            else
                obj.isActuated = false;
                obj.isOperating = false;
            end
        end

        function [msg, tripped] = getDetailedStatus(obj)
            % Requirement:
            % Generate precise timestamp and component state.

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