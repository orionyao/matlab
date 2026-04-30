classdef Main < handle
    % Main: Core controller for the Burglar Alarm System.
    % This class manages the system state, timers, and coordinates 
    % between sensors, UI, and notifications as per the UML diagram.

    properties (Access = private)
        sensors             % Array of Sensor objects
        ui                  % UIControl object
        alarmState          % bool: True if alarm is sounding
        pin                 % PIN object for authentication
        notification        % Notification object
        faceRecognition     % FaceRecognition object
        systemState         % String: "ARMED", "DISARMED", "ALARM"
        isAuthenticated     % bool: True if user is verified
        
        % Timers as defined in the Class Diagram
        attemptTimer        % timer: For PIN lockout handling
        entryDelayTimer     % timer: 60s entry delay
        exitDelayTimer      % timer: 60s exit delay
        emergencyTimer      % timer: 60s before notifying authorities
        inactivityTimer     % timer: 30s auto logout
        
        alarmStartTime      % datetime: Record when alarm started
    end

    methods
        %% Constructor
        function obj = Main()
            % Initializing UI and basic system states
            obj.ui = BurglarAlarmClient(); % Links to your UI .m file
            obj.systemState = "DISARMED";
            obj.alarmState = false;
            obj.isAuthenticated = false;

            % Example: Initialize the inactivity timer (30 seconds)
            obj.inactivityTimer = timer('Name', 'InactivityTimer', ...
                'ExecutionMode', 'fixedSpacing', ...
                'Period', 30, ...
                'TimerFcn', @(~,~)obj.handleInactivityTimeout());
            
            fprintf('Burglar Alarm System initialized in DISARMED mode.\n');
        end

        %% Core Methods defined in UML
        function loop(obj)
            % Main execution loop for monitoring system status
        end

        function updateSensors(obj)
            % Logic to poll and update current sensor readings
        end

        function processAlarm(obj)
            % Handle logical decisions when a sensor is triggered
        end

        function triggerAlarm(obj)
            % Action to take when system enters ALARM state
            obj.alarmState = true;
            obj.systemState = "ALARM";
            obj.alarmStartTime = datetime('now');
        end

        function sendNotification(obj, type)
            % Send alerts via the Notification object (e.g., "SMS", "Email")
        end

        function cancelEmergencyAlert(obj)
            % Stop the emergencyTimer from notifying authorities
        end

        function displayStatus(obj)
            % Update the UI Status Label to reflect current systemState
        end

        function processPINEntry(obj, inputString)
            % Validate PIN input and handle authentication logic
            % Example logic:
            if strcmp(inputString, "1234") % Replace with actual PIN object logic
                obj.disarmSystem();
            else
                fprintf('Incorrect PIN entered.\n');
            end
        end

        function processFaceRecognition(obj, result)
            % Handle input from the FaceRecognition component
        end

        function evaluateAuthentication(obj)
            % Overall check for PIN + Face Recognition results
        end

        function armSystem(obj)
            % Transition system to ARMED state
            obj.systemState = "ARMED";
            fprintf('System is now ARMED.\n');
        end

        function disarmSystem(obj)
            % Transition system to DISARMED state
            obj.systemState = "DISARMED";
            obj.alarmState = false;
            fprintf('System DISARMED.\n');
        end

        function startEntryDelay(obj)
            % Start the 60s entryDelayTimer
        end

        function startExitDelay(obj)
            % Start the 60s exitDelayTimer
        end

        function pollSensors(obj)
            % Individual check of each sensor in the sensors array
        end

        function result = verifyIntrusion(obj)
            % Return bool based on sensor and state logic
            result = false; 
        end

        function handleInactivityTimeout(obj)
            % Automatically log out or lock the UI after 30s
            fprintf('Inactivity timeout reached. Logging out...\n');
            obj.isAuthenticated = false;
        end

        function resetSystem(obj)
            % Return system to a clean DISARMED state
        end
    end
end