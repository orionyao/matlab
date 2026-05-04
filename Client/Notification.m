classdef Notification < handle
    properties
        message string = ""
        type string = "INFO"
        timestamp datetime
        priority double = 1
    end

    methods
        function obj = Notification(msg, type)
            obj.timestamp = datetime('now');

            if nargin >= 1
                obj.message = string(msg);
            end

            if nargin >= 2
                obj.type = string(type);
                obj.setPriority();
            end
        end

        function readFromMCU(obj, data)
            obj.deserialise(data);
        end

        function deserialise(obj, data)
            parts = split(string(data), ":");

            if numel(parts) < 4
                obj.type = "WARNING";
                obj.message = "Invalid notification received: " + string(data);
                obj.timestamp = datetime('now');
                obj.setPriority();
                return;
            end

            obj.type = strip(parts(3));

            % Joins the rest in case the message itself contains colons
            obj.message = strjoin(parts(4:end), ":");

            obj.timestamp = datetime('now');
            obj.setPriority();
        end

        function setPriority(obj)
            switch upper(string(obj.type))
                case "ALARM"
                    obj.priority = 3;
                case "WARNING"
                    obj.priority = 2;
                otherwise
                    obj.priority = 1;
            end
        end

        function display(obj, ui)
            formatted = obj.formatMessage();
            ui.showNotification(formatted);

            if upper(string(obj.type)) == "ALARM"
                ui.setAlarmStatus(obj.message);
            end
        end

        function str = formatMessage(obj)
            str = sprintf("[%s] %s - %s", ...
                upper(string(obj.type)), ...
                string(obj.timestamp, 'yyyy-MM-dd HH:mm:ss'), ...
                string(obj.message));
        end

        function t = getTimestamp(obj)
            t = obj.timestamp;
        end
    end
end