classdef Notification < handle
    
    %% Private properties
    properties (Access = private)
        message string
        type string
        timestamp datetime
        priority double = 1
    end

    %% Public methods
    methods (Access = public)
        function obj = Notification(msg)
            [type, message, timestamp] = obj.Deserialise(msg);

            obj.message = message;
            obj.type = type;
            obj.timestamp = timestamp;

            obj.Display();
        end

        function str = GetType(obj)
            str = obj.type;
        end
        
    end

    %% Private methods
    methods ( Access = private )

        %% DESERIALISE
        function [type, message, timestamp] = Deserialise(obj, data)
            % e.g. MCU:NOTIF:<ALARM/WARNING/INFO>:<message>
            parts = split(data, ":");

            type = parts(2);
            message = parts(3);
            timestamp = datetime('now');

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
        function Display(obj)
            if obj.priority == 3
                errordlg(obj.message, "Alert!", "modal");
            elseif obj.priority == 2
                warndlg(obj.message, "Warning!", "modal");
            else
                msgbox(obj.formatMessag , "Info", "modal");
            end
        end

        %% FORMAT
        function str = FormatMessage(obj)
            str = sprintf("[%s] %s - %s", ...
                obj.type, datestr(obj.timestamp), obj.message);
        end
    end
end