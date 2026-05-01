classdef UIControl < handle
    % UICONTROL: Controls visual system output and alert messaging.
    %
    % This version supports:
    % - normal status display
    % - red alarm display
    % - sensor list display
    % - CCTV / facial recognition operation display
    % - notifications
    % - accessibility settings
    % - data / recording / biometric consent messages

    properties
        statusMessage       % Current UI display message

        fontSize            % Current font size
        fontSizeMode        % small / medium / large
        fontColor           % Text color
        backgroundColor     % Background color
        highContrastEnabled % Whether high contrast mode is used
    end

    methods
        function obj = UIControl()
            obj.statusMessage = "Initialized";

            obj.fontSize = 18;
            obj.fontSizeMode = "medium";
            obj.fontColor = "White";
            obj.backgroundColor = "Black";
            obj.highContrastEnabled = true;

            fprintf('UIControl initialized.\n');
        end

        function setStatus(obj, msg)
            obj.statusMessage = string(msg);

            % Requirement:
            % If the message relates to locking, intrusion or access denial,
            % show red visual warning and instructions.
            %
            % Important:
            % Do not treat "alarm disabled for guest" as alarm active.

            lowerMsg = lower(string(msg));

            isAlarmMessage = contains(lowerMsg, "locked") || ...
                             contains(lowerMsg, "denied") || ...
                             contains(lowerMsg, "intrusion") || ...
                             contains(lowerMsg, "alarm active") || ...
                             contains(lowerMsg, "detected");

            isSafeMessage = contains(lowerMsg, "guest access enabled") || ...
                            contains(lowerMsg, "alarm disabled") || ...
                            contains(lowerMsg, "system disarmed") || ...
                            contains(lowerMsg, "unlocked without pin");

            if isAlarmMessage && ~isSafeMessage

                obj.setAlarmStatus(msg);

            else
                fprintf('\n------------------------------------------\n');
                fprintf('UI Display [NORMAL]\n');
                fprintf('MESSAGE: %s\n', obj.statusMessage);
                fprintf('FONT SIZE: %d\n', obj.fontSize);
                fprintf('FONT MODE: %s\n', obj.fontSizeMode);
                fprintf('TEXT COLOR: %s\n', obj.fontColor);
                fprintf('BACKGROUND: %s\n', obj.backgroundColor);
                fprintf('------------------------------------------\n\n');
            end
        end

        function setAlarmStatus(obj, msg)
            obj.statusMessage = string(msg);

            fprintf('\n##########################################\n');
            fprintf('!!! UI STATUS: RED / ALARM ACTIVE !!!\n');
            fprintf('MESSAGE: %s\n', obj.statusMessage);
            fprintf('INSTRUCTION: Enter 4-digit PIN to disable/unlock the system.\n');
            fprintf('If this is a false alarm, contact the administrator.\n');
            fprintf('##########################################\n\n');
        end

        function displaySensorList(~, sensorStatusList)
            % Requirement:
            % show list of sensors regularly obtained

            fprintf('\n========== SENSOR / ACTUATOR STATUS LIST ==========\n');

            if isempty(sensorStatusList)
                fprintf('No sensor data available.\n');
            else
                for i = 1:length(sensorStatusList)
                    fprintf('%s\n', sensorStatusList(i));
                end
            end

            fprintf('===================================================\n\n');
        end

        function displayOperationStatus(~, cctvStatus, faceStatus)
            % Requirement:
            % The system should show if CCTV and facial recognition is in operation.

            fprintf('\n========== OPERATION STATUS ==========\n');

            if cctvStatus
                fprintf('CCTV: IN OPERATION\n');
            else
                fprintf('CCTV: NOT IN OPERATION\n');
            end

            if faceStatus
                fprintf('Facial Recognition: IN OPERATION\n');
            else
                fprintf('Facial Recognition: NOT IN OPERATION\n');
            end

            fprintf('======================================\n\n');
        end

        function showNotification(~, msg)
            % Requirement:
            % notifications can be displayed at any time

            fprintf('\n**************** NOTIFICATION ****************\n');
            fprintf('%s\n', string(msg));
            fprintf('**********************************************\n\n');
        end

        function displayNotifications(~, notificationLog)
            fprintf('\n============== NOTIFICATION LOG ==============\n');

            if isempty(notificationLog)
                fprintf('No notifications.\n');
            else
                for i = 1:length(notificationLog)
                    fprintf('%s\n', notificationLog(i));
                end
            end

            fprintf('==============================================\n\n');
        end

        function displayEventLog(~, eventLog)
            fprintf('\n================ EVENT LOG ===================\n');

            if isempty(eventLog)
                fprintf('No event logs.\n');
            else
                for i = 1:length(eventLog)
                    fprintf('%s\n', eventLog(i));
                end
            end

            fprintf('==============================================\n\n');
        end

        function setFontSizeMode(obj, mode)
            % Requirement:
            % Font size selection: small / medium / large
            %
            % small  = 14
            % medium = 18
            % large  = 24

            mode = lower(string(mode));

            switch mode
                case "small"
                    obj.fontSize = 14;
                    obj.fontSizeMode = "small";

                case "medium"
                    obj.fontSize = 18;
                    obj.fontSizeMode = "medium";

                case "large"
                    obj.fontSize = 24;
                    obj.fontSizeMode = "large";

                otherwise
                    obj.fontSize = 18;
                    obj.fontSizeMode = "medium";
            end

            fprintf('Accessibility: Font size mode set to %s, size = %d.\n', ...
                obj.fontSizeMode, obj.fontSize);
        end

        function setExactFontSize(obj, sizeValue)
            % Requirement:
            % max font 24, min font 14

            sizeValue = round(sizeValue);

            if sizeValue < 14
                sizeValue = 14;
            elseif sizeValue > 24
                sizeValue = 24;
            end

            obj.fontSize = sizeValue;

            if sizeValue <= 14
                obj.fontSizeMode = "small";
            elseif sizeValue >= 24
                obj.fontSizeMode = "large";
            else
                obj.fontSizeMode = "medium";
            end

            fprintf('Accessibility: Exact font size set to %d.\n', obj.fontSize);
        end

        function setHighContrastTheme(obj)
            % Requirement:
            % background and text need good contrast

            obj.fontColor = "White";
            obj.backgroundColor = "Black";
            obj.highContrastEnabled = true;

            fprintf('Accessibility: High contrast theme applied. White text on black background.\n');
        end

        function setLightTheme(obj)
            % Still keeps contrast acceptable:
            % black text on white background.

            obj.fontColor = "Black";
            obj.backgroundColor = "White";
            obj.highContrastEnabled = true;

            fprintf('Accessibility: Light high contrast theme applied. Black text on white background.\n');
        end

        function showConsentStatus(~, dataDownloadEnabled, eventRecordingConsent, biometricDataConsent)
            fprintf('\n============== USER CONSENT STATUS ==============\n');

            fprintf('Data download enabled: %s\n', string(dataDownloadEnabled));
            fprintf('Event recording storage consent: %s\n', string(eventRecordingConsent));
            fprintf('Biometric data storage consent: %s\n', string(biometricDataConsent));

            fprintf('=================================================\n\n');
        end
    end
end