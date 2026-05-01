classdef UIControl < handle
    % UICONTROL: Manages visual settings and status display.
    % 100% matches the UML class diagram for full traceability.

    properties (Access = private)
        fontSize            % int
        fontColor           % Color (e.g., String or RGB vector)
        theme               % String
        displayMessage      % String
    end

    methods
        %% Constructor
        function obj = UIControl()
            obj.fontSize = 12;
            obj.fontColor = "Black";
            obj.theme = "Dark";
            obj.displayMessage = "System Ready";
            fprintf('UIControl initialized.\n');
        end

        %% Public Methods (Exactly as per Class Diagram)
        function changeFontSize(obj, size)
            % + changeFontSize(size:int):void
            obj.fontSize = size;
            fprintf('UI: Font size changed to %d.\n', obj.fontSize);
        end

        function changeTheme(obj, themeStr)
            % + changeTheme(theme:String):void
            obj.theme = themeStr;
            fprintf('UI: Theme changed to %s.\n', obj.theme);
        end

        function showSensorStatus(obj)
            % + showSensorStatus():void
            % Updates the UI display message with the latest status
            obj.displayMessage = "Sensors: All operational.";
            fprintf('UI Display -> [Status]: %s\n', obj.displayMessage);
        end

        function showAlarm(obj, msg)
            % + showAlarm(msg:String):void
            obj.displayMessage = "ALARM: " + msg;
            fprintf('UI Display -> [ALARM]: %s\n', obj.displayMessage);
        end

        function size = getFontSize(obj)
            % + getFontSize():int
            size = obj.fontSize;
        end
        
        %% Helper for Integration (To bridge Main and UI)
        function updateSensorDisplay(obj, sensorData)
            obj.displayMessage = "Active Data: " + sensorData;
            fprintf('UI Display -> [Data]: %s\n', sensorData);
        end
    end
end