classdef Main < handle
    % MAIN Core controller for the Burglar Alarm System
    % This class manages the system state, timers, and coordinates between 
    % the UI (BurglarAlarmClient) and the backend logic.

    properties (Access = private)
        % Component Instances
        sensors          % Array of Sensor objects
        ui               % Instance of BurglarAlarmClient (The UI)
        pinValue         % Stores the PIN object/logic
        notification     % Instance for notification services
        faceRecognition  % Instance for Face Recognition logic
        
        % System State Variables
        systemState = "DISARMED" % Possible states: "ARMED", "DISARMED", "ALARM"
        alarmState = false       % Boolean flag for active alarm
        isAuthenticated = false  % Boolean flag for user login status
        
        % Timers (Required by the Class Diagram)
        attemptTimer      % Handles PIN lockout period
        entryDelayTimer   % 60s delay after sensor trigger while ARMED
        exitDelayTimer    % 60s delay to allow user to leave after arming
        emergencyTimer    % 60s delay before notifying authorities
        inactivityTimer   % 30s auto-logout timer
        
        % Timestamp
        alarmStartTime    % Records when the alarm was triggered
    end

    methods
        function obj = Main()
            % Constructor: Initialize the UI and system defaults
            % Note: Ensure BurglarAlarmClient.m is in the same folder or path
            obj.ui = BurglarAlarmClient();
            obj.resetSystem();
            
            % Example: Initialize the inactivity timer (30 seconds)
            obj.inactivityTimer = timer('Name', 'InactivityTimer', ...
                'ExecutionMode', 'fixedSpacing', ...
                'Period', 30, ...
                'TimerFcn', @(~,~)obj.handleInactivityTimeout());
        end

        function loop(obj)
            % Main Loop: Continuously poll sensors or check system health
            while isvalid(obj.ui.UIFigure)
                obj.pollSensors();
                pause(0.1); % Reduce CPU usage
            end
        end

        %% Core Business Logic
        function armSystem(obj)
            % Arm the system if the user is authenticated
            if obj.isAuthenticated
                obj.startExitDelay();
                obj.systemState = "ARMED";
                obj.displayStatus();
            else
                fprintf('Access Denied: Please authenticate first.\n');
            end
        end

        function disarmSystem(obj)
            % Disarm the system and stop all active alarm/delay timers
            obj.systemState = "DISARMED";
            obj.alarmState = false;
            % Stop active timers if they are running
            stop([obj.entryDelayTimer, obj.emergencyTimer]); 
            obj.displayStatus();
        end

        function processPINEntry(obj, input)
            % Handle PIN input logic
            % Integration point: Validate 'input' against the stored PIN
            if strcmp(input, "1234") % Placeholder for correct PIN
                obj.isAuthenticated = true;
                obj.armSystem();
            else
                obj.isAuthenticated = false;
                obj.displayStatus();
                % Future: Trigger attemptTimer for lockout logic
            end
        end

        function triggerAlarm(obj)
            % Switch system to ALARM state and notify authorities
            obj.systemState = "ALARM";
            obj.alarmState = true;
            obj.alarmStartTime = datetime('now');
            obj.sendNotification("ALARM TRIGGERED");
            obj.displayStatus();
        end

        %% Timer Control
        function startEntryDelay(obj)
            % Starts the 60s entry delay countdown
            fprintf('Sensor triggered. Entry delay started (60s)...\n');
            % Logic: start(obj.entryDelayTimer);
        end

        function handleInactivityTimeout(obj)
            % Auto-logout user after 30s of inactivity
            obj.isAuthenticated = false;
            obj.displayStatus();
            fprintf('User logged out due to inactivity.\n');
        end

        %% Helper Methods
        function pollSensors(obj)
            % Periodically check the status of connected hardware sensors
            % If systemState == "ARMED" and sensor is high, call startEntryDelay()
        end

        function displayStatus(obj)
            % Updates the status label on the UI (BurglarAlarmClient)
            statusMsg = sprintf('State: %s | Auth: %d', obj.systemState, obj.isAuthenticated);
            obj.ui.StatusLabel.Text = "Status: " + statusMsg;
        end

        function sendNotification(obj, type)
            % Simulate sending a notification (Email/SMS)
            fprintf('Notification [%s] sent at %s\n', type, datestr(now));
        end

        function resetSystem(obj)
            % Reset all system flags to initial state
            obj.systemState = "DISARMED";
            obj.isAuthenticated = false;
            obj.alarmState = false;
        end
    end
end