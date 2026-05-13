classdef Main < handle
    % MAIN: Main controller for the Burglar Alarm System client.
    %
    % This class connects the client UI, simulated sensors, bridge
    % communication ports, PIN login, and checklist requirement features.
    %
    % It supports both:
    %   1. Bridge communication mode, when SerialReceiver is available.
    %   2. Simulation mode, when the bridge is not available.
    %
    % Important:
    % "Locked / PIN required" is treated as an access state, not an alarm.
    % "Access denied" is treated as a login failure, not an alarm.
    % Only real intrusion / alarm / violation events should trigger alarm UI.

    properties
        ui                          % Instance of UIControl
        sensors                     % Array of Sensor objects

        systemState                 % "ARMED", "DISARMED", "LOCKED"
        inactivityTimer             % Timer for inactivity lock
        sensorPollTimer             % Timer for regular sensor polling

        clientPort                  % Bridge port for client / MCU communication
        frPort                      % Bridge port for facial recognition communication
        bridgeConnected             % True if bridge ports are connected

        guestAccessGranted          % Allows temporary guest bypass

        cctvInOperation             % CCTV operation status
        faceRecognitionInOperation  % Facial recognition operation status

        eventLog                    % Stores event logs with timestamps
        notificationLog             % Stores notification logs

        dataDownloadEnabled         % User data download choice
        eventRecordingConsent       % User event recording storage consent
        biometricDataConsent        % User biometric data storage consent

        trainedFaces                % Local simulated face records
    end

    methods
        function obj = Main()
            % Constructor:
            % Initializes UI, system state, bridge communication, sensors,
            % timers, accessibility settings, and initial display.

            obj.ui = UIControl();

            obj.systemState = "DISARMED";
            obj.guestAccessGranted = false;

            obj.bridgeConnected = false;
            obj.clientPort = [];
            obj.frPort = [];

            obj.cctvInOperation = false;
            obj.faceRecognitionInOperation = false;

            obj.eventLog = strings(0);
            obj.notificationLog = strings(0);

            obj.dataDownloadEnabled = false;
            obj.eventRecordingConsent = false;
            obj.biometricDataConsent = false;

            obj.trainedFaces = strings(0);

            % Create simulated devices.
            % These support client-side demonstration and checklist testing.
            obj.sensors = [ ...
                Sensor(1, "Door Sensor", "Sensor"), ...
                Sensor(2, "Window Sensor", "Sensor"), ...
                Sensor(3, "Motion Sensor", "Sensor"), ...
                Sensor(4, "Siren", "Actuator"), ...
                Sensor(5, "CCTV Camera", "CCTV"), ...
                Sensor(6, "Facial Recognition", "FaceRecognition") ...
            ];

            % Timer for inactivity lock.
            obj.inactivityTimer = timer('Name', 'InactivityTimer', ...
                'ExecutionMode', 'fixedSpacing', ...
                'Period', 30, ...
                'TimerFcn', @(~,~)obj.handleInactivityTimeout());

            % Timer for regular sensor polling.
            obj.sensorPollTimer = timer('Name', 'SensorPollTimer', ...
                'ExecutionMode', 'fixedSpacing', ...
                'Period', 5, ...
                'TimerFcn', @(~,~)obj.pollSensors());

            fprintf('Main Client successfully initialized.\n');

            % Try to connect to the bridge ports.
            % According to the test.m example:
            %   ClientPort = SerialReceiver(5001, "CLI");
            %   FRPort     = SerialReceiver(5002, "FAC");
            %
            % If this fails, the client will keep working in simulation mode.
            obj.connectBridge();

            obj.ui.setStatus("Main Client initialized");
            obj.logEvent("Main Client initialized");

            % Apply default accessibility and initial displays.
            obj.applyDefaultAccessibility();
            obj.setOperationStatus(true, true);
            obj.showSensorList();

            % Show PIN login screen.
            % This requires PIN.m to support bridge or simulation fallback.
            obj.requestPIN();
        end

        function connectBridge(obj)
            % Attempts to connect to the bridge communication ports.
            %
            % If successful:
            %   clientPort is used for MCU/client communication.
            %   frPort is used for facial recognition communication.
            %
            % If unsuccessful:
            %   the client continues in simulation mode.

            try
                obj.clientPort = SerialReceiver(5001, "CLI");
                obj.frPort = SerialReceiver(5002, "FAC");

                obj.bridgeConnected = true;

                % The provided test.m uses pause(3) after creating receivers.
                pause(3);

                fprintf("Bridge connected successfully.\n");
                obj.logEvent("Bridge connected successfully.");
                obj.ui.showNotification("Bridge connected successfully.");

            catch ME
                obj.clientPort = [];
                obj.frPort = [];
                obj.bridgeConnected = false;

                fprintf("Bridge not connected. Running in simulation mode.\n");
                fprintf("Reason: %s\n", ME.message);

                obj.logEvent("Bridge not connected. Simulation mode enabled.");
                obj.ui.showNotification("Bridge not connected. Running in simulation mode.");
            end
        end

        function startClient(obj)
            % Starts automatic sensor polling.

            obj.ui.showNotification("Client started. Sensor polling is active.");
            obj.logEvent("Client started.");

            if strcmp(obj.sensorPollTimer.Running, "off")
                start(obj.sensorPollTimer);
            end
        end

        function stopClient(obj)
            % Stops automatic sensor polling.

            obj.ui.showNotification("Client stopped. Sensor polling is paused.");
            obj.logEvent("Client stopped.");

            if strcmp(obj.sensorPollTimer.Running, "on")
                stop(obj.sensorPollTimer);
            end
        end

        function pollSensors(obj)
            % Polls all sensors/devices and updates the UI.
            %
            % This supports the requirement:
            % The display shall show information about each sensor and actuator,
            % including whether actuated or not, and a timestamp.
            %
            % If the system is ARMED and a sensor is tripped, an alarm is triggered.

            obj.ui.setStatus("Polling sensors...");
            obj.logEvent("Polling sensors.");

            sensorStatusList = strings(0);

            for s = obj.sensors
                s.readData();

                [statusMsg, isTripped] = s.getDetailedStatus();

                sensorStatusList(end+1) = string(statusMsg);
                obj.logEvent(string(statusMsg));

                % Update CCTV and facial recognition operation status.
                if s.type == "CCTV"
                    obj.cctvInOperation = s.isOperating;
                elseif s.type == "FaceRecognition"
                    obj.faceRecognitionInOperation = s.isOperating;
                end

                % Only intrusion while ARMED should trigger an actual alarm.
                if isTripped && strcmp(obj.systemState, "ARMED")
                    obj.systemState = "LOCKED";

                    alarmMsg = "INTRUSION DETECTED! Enter PIN immediately to disable/unlock the system.";
                    obj.ui.setAlarmStatus(alarmMsg);

                    obj.logEvent("Intrusion detected by " + s.name);
                    obj.addNotification("Intrusion detected by " + s.name);
                end
            end

            obj.ui.displaySensorList(sensorStatusList);
            obj.showOperationStatus();
        end

        function requestPINResult = requestPIN(obj)
            % Requests PIN authentication.
            %
            % Important:
            % "System Locked - Enter PIN" is not treated as an alarm.
            % It is only a login/access state.

            requestPINResult = false;

            if obj.guestAccessGranted
                obj.systemState = "DISARMED";

                obj.ui.setStatus("Guest Access: System Unlocked without PIN");
                obj.logEvent("Guest access used. System unlocked without PIN.");

                obj.guestAccessGranted = false;
                requestPINResult = true;
                return;
            end

            obj.systemState = "LOCKED";
            obj.ui.setStatus("System Locked - Enter PIN");
            obj.logEvent("System locked. PIN requested.");

            % PIN.m should support:
            %   PIN(obj.clientPort)
            % and use the bridge if available.
            % If no bridge is available, PIN.m should fall back to simulation.
            try
                if obj.bridgeConnected && ~isempty(obj.clientPort)
                    pin = PIN(obj.clientPort);
                else
                    pin = PIN();
                end
            catch
                pin = PIN();
            end

            result = pin.show();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Disarmed");
                obj.logEvent("Correct PIN entered. System disarmed.");
                requestPINResult = true;
            else
                % Incorrect PIN should not automatically trigger alarm state.
                obj.ui.setStatus("Access Denied - Incorrect PIN");
                obj.logEvent("Access denied. Incorrect PIN or authentication failed.");
                obj.addNotification("Access denied after PIN attempt.");
                requestPINResult = false;
            end
        end

        function handleInactivityTimeout(obj)
            % Locks the system after inactivity.

            fprintf('Inactivity detected. Locking system...\n');

            obj.systemState = "LOCKED";
            obj.ui.setStatus("System Locked - Inactivity Timeout");
            obj.logEvent("Inactivity detected. System locked.");

            result = obj.requestPIN();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Unlocked");
                obj.logEvent("System unlocked after inactivity timeout.");
            end
        end

        function disarmSystem(obj)
            % Attempts to disarm the system through PIN authentication.

            result = obj.requestPIN();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Disarmed");
                obj.logEvent("System disarmed.");
            else
                obj.ui.setStatus("Access Denied - System remains locked");
                obj.logEvent("Disarm failed. Access denied.");
            end
        end

        function armSystem(obj)
            % Arms the alarm system.

            obj.systemState = "ARMED";
            obj.ui.setStatus("System Armed");
            obj.logEvent("System armed.");
            obj.addNotification("System is now armed.");
        end

        function enableGuestAccess(obj)
            % Enables guest access.
            %
            % This supports the requirement:
            % Can disable the alarm for a guest.

            obj.guestAccessGranted = true;
            obj.systemState = "DISARMED";

            obj.ui.setStatus("Guest Access Enabled: alarm disabled for guest.");
            obj.logEvent("Guest access enabled.");
            obj.addNotification("Guest access enabled. Alarm disabled for guest.");
        end

        function disableGuestAccess(obj)
            % Disables guest access.

            obj.guestAccessGranted = false;

            obj.ui.setStatus("Guest Access Disabled");
            obj.logEvent("Guest access disabled.");
            obj.addNotification("Guest access disabled.");
        end

        function setOperationStatus(obj, cctvStatus, faceStatus)
            % Sets and displays CCTV and facial recognition operation status.
            %
            % This supports the requirement:
            % The system should show if CCTV and facial recognition are in operation.

            obj.cctvInOperation = logical(cctvStatus);
            obj.faceRecognitionInOperation = logical(faceStatus);

            for s = obj.sensors
                if s.type == "CCTV"
                    s.isOperating = obj.cctvInOperation;
                elseif s.type == "FaceRecognition"
                    s.isOperating = obj.faceRecognitionInOperation;
                end
            end

            obj.showOperationStatus();

            obj.logEvent("CCTV operation: " + string(obj.cctvInOperation) + ...
                ", Face Recognition operation: " + string(obj.faceRecognitionInOperation));
        end

        function showOperationStatus(obj)
            % Displays CCTV and facial recognition operation status in the UI.

            obj.ui.displayOperationStatus(obj.cctvInOperation, obj.faceRecognitionInOperation);
        end

        function showSensorList(obj)
            % Displays the current sensor/device list without reading new data.

            sensorStatusList = strings(0);

            for s = obj.sensors
                [statusMsg, ~] = s.getDetailedStatus();
                sensorStatusList(end+1) = string(statusMsg);
            end

            obj.ui.displaySensorList(sensorStatusList);
            obj.logEvent("Sensor list displayed.");
        end

        function addNotification(obj, msg)
            % Adds and displays a notification.

            ts = string(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
            fullMsg = "[" + ts + "] " + string(msg);

            obj.notificationLog(end+1) = fullMsg;
            obj.ui.showNotification(fullMsg);
        end

        function showNotifications(obj)
            % Displays all notifications.

            obj.ui.displayNotifications(obj.notificationLog);
        end

        function trainNewFace(obj, personName, imagePath)
            % Adds or trains a new face.
            %
            % If bridge communication is available, this function sends a
            % facial-recognition request through frPort.
            %
            % If bridge communication is not available, it works in simulation mode.
            %
            % This supports:
            %   - The user can upload a photo to add a new face.
            %   - Biometric data requires user consent.

            if nargin < 3
                imagePath = "";
            end

            personName = string(personName);
            imagePath = string(imagePath);

            if ~obj.biometricDataConsent
                obj.ui.setAlarmStatus("Cannot train face: biometric data consent is required.");
                obj.logEvent("Face training blocked because biometric consent was not provided.");
                return;
            end

            if strlength(personName) == 0
                obj.ui.setStatus("Cannot train face: person name is empty.");
                obj.logEvent("Face training blocked because person name was empty.");
                return;
            end

            % If the bridge is connected, send a facial recognition request.
            % The exact message format may need to match the implementation
            % rough document for Yao's facial recognition software.
            if obj.bridgeConnected && ~isempty(obj.frPort)
                try
                    % Placeholder communication format.
                    % This should be adjusted if the Google Doc specifies
                    % a different exact format.
                    message = "FAC:ADD_FACE:" + personName + ":" + imagePath;

                    obj.frPort.Write(message);

                    obj.ui.showNotification("Face add request sent through facial recognition bridge: " + personName);
                    obj.logEvent("Face add request sent through FR bridge: " + message);

                catch ME
                    obj.ui.setStatus("Facial recognition bridge request failed.");
                    obj.logEvent("FR bridge request failed: " + ME.message);
                end
            else
                obj.ui.showNotification("Simulation mode: new face trained/added locally: " + personName);
                obj.logEvent("Simulation mode face training: " + personName);
            end

            % Local record for UI/demo tracking.
            newFaceRecord = "Name: " + personName + ", Image: " + imagePath;
            obj.trainedFaces(end+1) = newFaceRecord;
        end

        function setDataDownloadChoice(obj, choice)
            % Sets whether the user allows data download.

            obj.dataDownloadEnabled = logical(choice);

            if obj.dataDownloadEnabled
                obj.ui.showNotification("Data download option enabled.");
                obj.logEvent("User enabled data download.");
            else
                obj.ui.showNotification("Data download option disabled.");
                obj.logEvent("User disabled data download.");
            end
        end

        function downloadData(obj)
            % Downloads or displays stored event data if the user opted in.

            if ~obj.dataDownloadEnabled
                obj.ui.setStatus("Data download is disabled by user choice.");
                obj.logEvent("Download blocked because user disabled data download.");
                return;
            end

            obj.ui.showNotification("Data downloaded successfully.");
            obj.logEvent("Data downloaded.");

            fprintf('\n===== DOWNLOADED DATA SIMULATION =====\n');
            for i = 1:length(obj.eventLog)
                fprintf('%s\n', obj.eventLog(i));
            end
            fprintf('======================================\n\n');
        end

        function setEventRecordingConsent(obj, choice)
            % Stores whether the user consents to storing event recordings.

            obj.eventRecordingConsent = logical(choice);

            if obj.eventRecordingConsent
                obj.ui.showNotification("User consented to storing event recordings.");
                obj.logEvent("Event recording consent granted.");
            else
                obj.ui.showNotification("User chose not to store event recordings.");
                obj.logEvent("Event recording consent denied.");
            end
        end

        function viewVideoRecording(obj, videoPath)
            % Opens a local video recording file from the computer.
            %
            % This supports the requirement:
            % A video recording should be viewable.
            %
            % Example:
            %   main.viewVideoRecording("sample_event_recording.mp4")
            %
            % If the file exists, it opens using the default computer application.
            % If the file does not exist, the UI shows a notification.

            if nargin < 2 || strlength(string(videoPath)) == 0
                videoPath = "sample_event_recording.mp4";
            end

            videoPath = string(videoPath);

            obj.ui.showNotification("Trying to open video recording: " + videoPath);
            obj.logEvent("Video recording requested: " + videoPath);

            if isfile(videoPath)
                obj.ui.showNotification("Opening video recording: " + videoPath);
                obj.logEvent("Video recording opened: " + videoPath);

                try
                    if ispc
                        winopen(char(videoPath));
                    elseif ismac
                        system("open " + """" + videoPath + """");
                    else
                        system("xdg-open " + """" + videoPath + """");
                    end
                catch ME
                    obj.ui.setStatus("Could not open video recording.");
                    obj.logEvent("Failed to open video recording: " + ME.message);
                end
            else
                obj.ui.showNotification("Video recording file not found: " + videoPath);
                obj.logEvent("Video recording file not found: " + videoPath);

                fprintf('\n========== VIDEO RECORDING VIEWER ==========\n');
                fprintf('Video file was not found.\n');
                fprintf('Expected file path: %s\n', videoPath);
                fprintf('Place a video file in the Client folder or pass the full file path.\n');
                fprintf('Example: main.viewVideoRecording("sample_event_recording.mp4")\n');
                fprintf('============================================\n\n');
            end
        end

        function setBiometricDataConsent(obj, choice)
            % Sets biometric data consent.
            %
            % This supports GDPR-style biometric consent handling.

            obj.biometricDataConsent = logical(choice);

            if obj.biometricDataConsent
                obj.ui.showNotification("Biometric data consent granted.");
                obj.logEvent("Biometric data consent granted.");
            else
                obj.ui.showNotification("Biometric data consent denied.");
                obj.logEvent("Biometric data consent denied.");
            end
        end

        function setFontSizeMode(obj, mode)
            % Sets display font size mode: small, medium, or large.

            obj.ui.setFontSizeMode(mode);
            obj.logEvent("Font size mode changed to " + string(mode));
        end

        function setExactFontSize(obj, sizeValue)
            % Sets exact font size while enforcing limits 14 to 24.

            obj.ui.setExactFontSize(sizeValue);
            obj.logEvent("Exact font size changed to " + string(sizeValue));
        end

        function applyDefaultAccessibility(obj)
            % Applies default accessibility settings:
            % medium font size and high contrast theme.

            obj.ui.setFontSizeMode("medium");
            obj.ui.setHighContrastTheme();

            obj.logEvent("Default accessibility settings applied.");
        end

        function logEvent(obj, msg)
            % Adds an event log entry with a timestamp.

            ts = string(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
            logMsg = "[" + ts + "] " + string(msg);

            obj.eventLog(end+1) = logMsg;
        end

        function showEventLog(obj)
            % Displays the event log.

            obj.ui.displayEventLog(obj.eventLog);
        end

        function delete(obj)
            % Cleans up timers when the Main object is deleted.

            try
                if ~isempty(obj.inactivityTimer) && isvalid(obj.inactivityTimer)
                    stop(obj.inactivityTimer);
                    delete(obj.inactivityTimer);
                end
            catch
            end

            try
                if ~isempty(obj.sensorPollTimer) && isvalid(obj.sensorPollTimer)
                    stop(obj.sensorPollTimer);
                    delete(obj.sensorPollTimer);
                end
            catch
            end

            fprintf('Main Client deleted safely.\n');
        end
    end
end