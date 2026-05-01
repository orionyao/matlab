classdef UIControl < handle
    % UICONTROL: Manages visual settings and sensor display messages.
    % Enhanced to display sensor readings as required by the team.

    properties (Access = private)
        fontSize = 12
        theme = "Dark"
        displayMessage = "System Ready"
    end

    methods
        %% Constructor
        function obj = UIControl()
            % Initializes UI settings with default values
            obj.fontSize = 12;
            obj.theme = "Dark";
            obj.displayMessage = "System Ready";
            fprintf('UIControl initialized with %s theme.\n', obj.theme);
        end

        %% Public Methods
        function updateSensorDisplay(obj, sensorData)
            % UPDATESENSORDISPLAY: Fills the gap mentioned by Ryan.
            % Prints out sensor readings to simulate UI display updates.
            obj.displayMessage = "Active Data: " + sensorData;
            fprintf('UI Display -> [Sensors Zone]: %s\n', sensorData);
        end

        function setStatus(obj, statusMsg)
            % SETSTATUS: Updates the main system status on UI.
            obj.displayMessage = statusMsg;
            fprintf('UI Display -> [System Status]: %s\n', obj.displayMessage);
        end

        function showAlarm(obj, alarmMsg)
            % SHOWALARM: Shows a specific alarm/alert message.
            obj.displayMessage = "ALARM ALERT: " + alarmMsg;
            fprintf('UI Display -> [ALARM]: %s\n', obj.displayMessage);
        end

        function size = getFontSize(obj)
            % GETFONTSIZE: Returns the current font size.
            size = obj.fontSize;
        end
    end
end