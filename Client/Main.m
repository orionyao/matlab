classdef Main < handle
    % MAIN: Optimized controller for Burglar Alarm System
    % Integrates UI, Sensors, and PIN Service as per Ryan's instructions.

    properties
        ui                  % Instance of UIControl
        sensors             % Array of Sensor objects
        systemState         % "ARMED", "DISARMED", "LOCKED"
        inactivityTimer     % 30s timeout timer
<<<<<<< HEAD
        clientPort          % Port for CLIENT
=======
        guestAccessGranted  % Logical flag for guest bypass (New requirement support)

        % =========================
        % Added properties for checklist requirements
        % =========================
        sensorPollTimer             % Timer for regularly obtaining sensor list
        cctvInOperation             % Shows if CCTV is operating
        faceRecognitionInOperation  % Shows if facial recognition is operating
        eventLog                    % Stores status and event logs with timestamps
        notificationLog             % Stores notifications that can be displayed anytime

        dataDownloadEnabled         % User can choose whether to download data
        eventRecordingConsent       % User can agree/disagree to store event recordings
        biometricDataConsent        % User must consent before biometric data is stored

        trainedFaces                % Stores added/trained face information
>>>>>>> f8ae65a (Update client checklist features)
    end

    methods
        function obj = Main()
            % Initialization
            obj.ui = UIControl();
            obj.systemState = "DISARMED";
            obj.guestAccessGranted = false; % Default false

            % =========================
            % Added initialization
            % =========================
            obj.cctvInOperation = false;
            obj.faceRecognitionInOperation = false;

            obj.eventLog = strings(0);
            obj.notificationLog = strings(0);

            obj.dataDownloadEnabled = false;
            obj.eventRecordingConsent = false;
            obj.biometricDataConsent = false;

            obj.trainedFaces = strings(0);

            % Initialize sensors
            % Original code kept: obj.sensors = [Sensor(1), Sensor(2)];
            % Added more meaningful sensor names/types
            obj.sensors = [ ...
                Sensor(1, "Door Sensor", "Sensor"), ...
                Sensor(2, "Window Sensor", "Sensor"), ...
                Sensor(3, "Motion Sensor", "Sensor"), ...
                Sensor(4, "Siren", "Actuator"), ...
                Sensor(5, "CCTV Camera", "CCTV"), ...
                Sensor(6, "Facial Recognition", "FaceRecognition") ...
            ];

            % Setup Inactivity Timer (30s)
            obj.inactivityTimer = timer('Name', 'InactivityTimer', ...
                'ExecutionMode', 'fixedSpacing', ...
                'Period', 30, ...
                'TimerFcn', @(~,~)obj.handleInactivityTimeout());

            % =========================
            % Added regular sensor polling timer
            % This supports: list of sensors regularly obtained
            % =========================
            obj.sensorPollTimer = timer('Name', 'SensorPollTimer', ...
                'ExecutionMode', 'fixedSpacing', ...
                'Period', 5, ...
                'TimerFcn', @(~,~)obj.pollSensors());

            fprintf('Main Client successfully initialized.\n');
<<<<<<< HEAD
            obj.clientPort = SerialReceiver(5001, "CLI");
            pause(0.01);
=======

            obj.ui.setStatus("Main Client initialized");
            obj.logEvent("Main Client initialized");

            % Display initial settings and checklist status
            obj.applyDefaultAccessibility();
            obj.setOperationStatus(true, true);
            obj.showSensorList();

            % Original PIN request kept
>>>>>>> f8ae65a (Update client checklist features)
            obj.requestPIN();
        end

        function startClient(obj)
            % Starts the client monitoring loop
            obj.ui.showNotification("Client started. Sensor polling is active.");
            obj.logEvent("Client started");

            if strcmp(obj.sensorPollTimer.Running, "off")
                start(obj.sensorPollTimer);
            end
        end

        function stopClient(obj)
            % Stops the client monitoring loop
            obj.ui.showNotification("Client stopped. Sensor polling is paused.");
            obj.logEvent("Client stopped");

            if strcmp(obj.sensorPollTimer.Running, "on")
                stop(obj.sensorPollTimer);
            end
        end

        function pollSensors(obj)
            % POLLING LOGIC
            % Ryan's Instruction: If no Arduino, return true/skip read-write.
            %
            % Added:
            % 1. regularly obtains sensor list
            % 2. displays sensor and actuator status with timestamp
            % 3. shows if CCTV and facial recognition are in operation
            % 4. triggers red alarm UI when intrusion is detected

            obj.ui.setStatus("Polling sensors...");
            obj.logEvent("Polling sensors");

            sensorStatusList = strings(0);

            for s = obj.sensors
                s.readData();

                % Fetch status and print timestamp
                [statusMsg, isTripped] = s.getDetailedStatus();

                sensorStatusList(end+1) = string(statusMsg);
                obj.logEvent(string(statusMsg));

                % Update special operation states
                if s.type == "CCTV"
                    obj.cctvInOperation = s.isOperating;
                end

                if s.type == "FaceRecognition"
                    obj.faceRecognitionInOperation = s.isOperating;
                end

                % Requirement: Trigger alarm if tripped while armed
                if isTripped && strcmp(obj.systemState, "ARMED")
                    obj.systemState = "LOCKED";
                    obj.ui.setAlarmStatus( ...
                        "INTRUSION DETECTED! Enter PIN immediately to disable/unlock the system.");
                    obj.logEvent("Intrusion detected by " + s.name);
                    obj.addNotification("Intrusion detected by " + s.name);
                end
            end

            obj.ui.displaySensorList(sensorStatusList);
            obj.showOperationStatus();

            % --- SKIP HARDWARE CHECK (BYPASS) ---
            return;
        end

        function requestPINResult = requestPIN(obj)
            % Check if the admin has enabled guest bypass
            requestPINResult = false;

            if obj.guestAccessGranted
                obj.systemState = "DISARMED";
                obj.ui.setStatus("Guest Access: System Unlocked without PIN");
                obj.logEvent("Guest access used. System unlocked without PIN.");
                obj.guestAccessGranted = false; % Reset flag
                requestPINResult = true;
                return;
            end

            obj.systemState = "LOCKED";
            obj.ui.setStatus("System Locked - Enter PIN");
            obj.logEvent("System locked. PIN requested.");

            pin = PIN(obj.clientPort);
            result = pin.show();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Disarmed");
                obj.logEvent("Correct PIN entered. System disarmed.");
                requestPINResult = true;
            else
                obj.ui.setAlarmStatus("Access Denied");
                obj.logEvent("Access denied. Incorrect PIN or authentication failed.");
                obj.addNotification("Access denied after PIN attempt.");
                requestPINResult = false;
            end
        end

        function handleInactivityTimeout(obj)
            fprintf('Inactivity detected. Locking system...\n');

            obj.systemState = "LOCKED";
            obj.ui.setStatus("System Locked");
            obj.logEvent("Inactivity detected. System locked.");

            result = obj.requestPIN();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Unlocked");
                obj.logEvent("System unlocked after inactivity timeout.");
            end
        end

        function disarmSystem(obj)
            result = obj.requestPIN();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Disarmed");
                obj.logEvent("System disarmed.");
            else
                obj.ui.setAlarmStatus("Access Denied");
                obj.logEvent("Disarm failed. Access denied.");
            end
        end

        % =====================================================
        % Added functions for the 11 checklist requirements
        % =====================================================

        function armSystem(obj)
            obj.systemState = "ARMED";
            obj.ui.setStatus("System Armed");
            obj.logEvent("System armed.");
            obj.addNotification("System is now armed.");
        end

        function enableGuestAccess(obj)
            % Requirement: Can disable the alarm for a guest
            obj.guestAccessGranted = true;
            obj.systemState = "DISARMED";

            obj.ui.setStatus("Guest Access Enabled: alarm disabled for guest.");
            obj.logEvent("Guest access enabled.");
            obj.addNotification("Guest access enabled. Alarm disabled for guest.");
        end

        function disableGuestAccess(obj)
            obj.guestAccessGranted = false;

            obj.ui.setStatus("Guest Access Disabled");
            obj.logEvent("Guest access disabled.");
            obj.addNotification("Guest access disabled.");
        end

        function setOperationStatus(obj, cctvStatus, faceStatus)
            % Requirement 11:
            % The system should show if the CCTV and facial recognition is in operation.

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
            % Shows CCTV and facial recognition operation status
            obj.ui.displayOperationStatus(obj.cctvInOperation, obj.faceRecognitionInOperation);
        end

        function showSensorList(obj)
            % Shows current list of sensors and actuators
            sensorStatusList = strings(0);

            for s = obj.sensors
                [statusMsg, ~] = s.getDetailedStatus();
                sensorStatusList(end+1) = string(statusMsg);
            end

            obj.ui.displaySensorList(sensorStatusList);
            obj.logEvent("Sensor list displayed.");
        end

        function addNotification(obj, msg)
            % Requirement:
            % notifications can be displayed at any time

            ts = string(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
            fullMsg = "[" + ts + "] " + string(msg);

            obj.notificationLog(end+1) = fullMsg;
            obj.ui.showNotification(fullMsg);
        end

        function showNotifications(obj)
            obj.ui.displayNotifications(obj.notificationLog);
        end

        function trainNewFace(obj, personName, imagePath)
            % Requirement:
            % User can upload photo to add/train a new face
            %
            % This is currently simulated.
            % Later, imagePath can be sent to facial recognition module.

            if nargin < 3
                imagePath = "";
            end

            if ~obj.biometricDataConsent
                obj.ui.setAlarmStatus("Cannot train face: biometric data consent is required.");
                obj.logEvent("Face training blocked because biometric consent was not provided.");
                return;
            end

            if strlength(string(personName)) == 0
                obj.ui.setAlarmStatus("Cannot train face: person name is empty.");
                return;
            end

            newFaceRecord = "Name: " + string(personName) + ", Image: " + string(imagePath);
            obj.trainedFaces(end+1) = newFaceRecord;

            obj.ui.showNotification("New face trained/added: " + string(personName));
            obj.logEvent("New face trained: " + string(personName));
        end

        function setDataDownloadChoice(obj, choice)
            % Requirement:
            % User can choose whether to download data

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
            % Simulated data download
            if ~obj.dataDownloadEnabled
                obj.ui.setAlarmStatus("Data download is disabled by user choice.");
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
            % Requirement:
            % User can agree not to store event recordings

            obj.eventRecordingConsent = logical(choice);

            if obj.eventRecordingConsent
                obj.ui.showNotification("User consented to storing event recordings.");
                obj.logEvent("Event recording consent granted.");
            else
                obj.ui.showNotification("User chose not to store event recordings.");
                obj.logEvent("Event recording consent denied.");
            end
        end

        function setBiometricDataConsent(obj, choice)
            % Requirement:
            % System needs user consent before storing biometric data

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
            % Requirement:
            % Font size selection: small / medium / large
            %
            % Small = 14
            % Medium = 18
            % Large = 24

            obj.ui.setFontSizeMode(mode);
            obj.logEvent("Font size mode changed to " + string(mode));
        end

        function setExactFontSize(obj, sizeValue)
            % Requirement:
            % Maximum font 24, minimum font 14

            obj.ui.setExactFontSize(sizeValue);
            obj.logEvent("Exact font size changed to " + string(sizeValue));
        end

        function applyDefaultAccessibility(obj)
            % Requirement:
            % background and text need good contrast
            % font size should follow allowed range

            obj.ui.setFontSizeMode("medium");
            obj.ui.setHighContrastTheme();
            obj.logEvent("Default accessibility settings applied.");
        end

        function logEvent(obj, msg)
            % Requirement:
            % display sensor/actuator status and record timestamp

            ts = string(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
            logMsg = "[" + ts + "] " + string(msg);

            obj.eventLog(end+1) = logMsg;
        end

        function showEventLog(obj)
            obj.ui.displayEventLog(obj.eventLog);
        end

        function delete(obj)
            % Clean up timers safely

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