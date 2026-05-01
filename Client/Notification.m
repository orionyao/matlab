classdef Notification < handle
    properties
        message string
        type string
        timestamp datetime
        priority double = 1
    end

    methods
        function obj = Notification(msg, type)
            if nargin > 0
                obj.message = msg;
                obj.type = type;
                obj.timestamp = datetime('now');
            end
        end

        %% READ FROM MCU STRING
        function readFromMCU(obj, data)
            % Example input:
            % "CLI:NOTIF:ALARM:Alarm has been triggered!"

            obj.deserialise(data);
        end

        %% DESERIALISE
        function deserialise(obj, data)
            parts = split(data, ":");

            if numel(parts) < 4
                return;
            end

            obj.type = parts(3);
            obj.message = parts(4);
            obj.timestamp = datetime('now');

            % Priority logic
            switch obj.type
                case "ALARM"
                    obj.priority = 3;
                case "WARNING"
                    obj.priority = 2;
                otherwise
                    obj.priority = 1;
            end
        end

        %% DISPLAY VIA UI
        function display(obj, ui)
            formatted = obj.formatMessage();
            ui.setStatus(formatted);
        end

        %% FORMAT
        function str = formatMessage(obj)
            str = sprintf("[%s] %s - %s", ...
                obj.type, datestr(obj.timestamp), obj.message);
        end

        function t = getTimestamp(obj)
            t = obj.timestamp;
        end
    end
end