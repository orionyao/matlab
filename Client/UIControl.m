classdef UIControl < handle
    % UICONTROL: Manages the visual settings and display messages of the UI.
    % This class handles font settings, themes, and status displays
    % as defined in the UML class diagram.

    properties (Access = private)
        fontSize        % int: The size of the text display
        fontColor       % Color: The RGB or preset color of the text
        theme           % String: The current theme (e.g., "Light", "Dark")
        displayMessage  % String: The current message shown on the UI
    end

    methods
        %% Constructor
        function obj = UIControl()
            % UICONTROL Construct an instance of this class
            % Initializes UI with default values.
            obj.fontSize = 12;
            obj.fontColor = [0 0 0]; % Default Black
            obj.theme = "Light";
            obj.displayMessage = "System Ready";
            
            fprintf('UIControl initialized with %s theme.\n', obj.theme);
        end

        %% Public Methods defined in UML
        function changeFontSize(obj, size)
            % CHANGEFONTSIZE: Updates the fontSize property.
            % @param size (int): New font size value.
            obj.fontSize = size;
            fprintf('Font size changed to: %d\n', obj.fontSize);
        end

        function changeTheme(obj, themeName)
            % CHANGETHEME: Updates the UI theme setting.
            % @param themeName (String): Name of the theme to apply.
            obj.theme = themeName;
            fprintf('Theme updated to: %s\n', obj.theme);
        end

        function showSensorStatus(obj)
            % SHOWSENSORSTATUS: Logic to display current sensor readings on UI.
            obj.displayMessage = "Displaying Sensor Status...";
            disp(obj.displayMessage);
        end

        function showAlarm(obj, msg)
            % SHOWALARM: Displays a specific alarm message on the UI.
            % @param msg (String): The alarm message to show.
            obj.displayMessage = "ALARM: " + msg;
            obj.fontColor = [1 0 0]; % Change text to Red for alarm
            fprintf('UI ALERT: %s\n', obj.displayMessage);
        end

        function size = getFontSize(obj)
            % GETFONTSIZE: Returns the current font size.
            % @return size (int): The current font size.
            size = obj.fontSize;
        end
    end
end