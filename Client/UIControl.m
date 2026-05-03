classdef UIControl < handle
    % UICONTROL: Graphical UI for Burglar Alarm System client.
    %
    % This GUI displays:
    % - system status
    % - alarm messages
    % - sensor / actuator list
    % - CCTV / facial recognition operation status
    % - notifications
    % - event logs
    % - accessibility font size / contrast state

    properties
        statusMessage

        fontSize
        fontSizeMode
        fontColor
        backgroundColor
        highContrastEnabled

        UIFigure
        TitleLabel
        StatusLabel
        InstructionLabel
        SensorTextArea
        OperationLabel
        NotificationTextArea
        EventLogTextArea
    end

    methods
        function obj = UIControl()
            obj.statusMessage = "Initialized";

            obj.fontSize = 18;
            obj.fontSizeMode = "medium";
            obj.fontColor = "White";
            obj.backgroundColor = "Black";
            obj.highContrastEnabled = true;

            obj.createGUI();

            fprintf('UIControl initialized.\n');
        end

        function createGUI(obj)
            obj.UIFigure = uifigure('Name', 'Burglar Alarm Client UI');
            obj.UIFigure.Position = [200 100 760 560];
            obj.UIFigure.Color = [0 0 0];

            obj.TitleLabel = uilabel(obj.UIFigure);
            obj.TitleLabel.Position = [20 515 720 30];
            obj.TitleLabel.Text = 'Burglar Alarm Client - System Monitor';
            obj.TitleLabel.FontSize = 22;
            obj.TitleLabel.FontWeight = 'bold';
            obj.TitleLabel.FontColor = [1 1 1];

            obj.StatusLabel = uilabel(obj.UIFigure);
            obj.StatusLabel.Position = [20 470 720 32];
            obj.StatusLabel.Text = 'Status: Initialized';
            obj.StatusLabel.FontSize = 18;
            obj.StatusLabel.FontWeight = 'bold';
            obj.StatusLabel.FontColor = [0 1 0];

            obj.InstructionLabel = uilabel(obj.UIFigure);
            obj.InstructionLabel.Position = [20 440 720 24];
            obj.InstructionLabel.Text = 'Instruction: Waiting for system update';
            obj.InstructionLabel.FontSize = 14;
            obj.InstructionLabel.FontColor = [1 1 1];

            sensorTitle = uilabel(obj.UIFigure);
            sensorTitle.Position = [20 405 300 22];
            sensorTitle.Text = 'Sensor / Actuator Status';
            sensorTitle.FontSize = 15;
            sensorTitle.FontWeight = 'bold';
            sensorTitle.FontColor = [1 1 1];

            obj.SensorTextArea = uitextarea(obj.UIFigure);
            obj.SensorTextArea.Position = [20 245 720 160];
            obj.SensorTextArea.Editable = 'off';
            obj.SensorTextArea.FontSize = 13;
            obj.SensorTextArea.Value = {'No sensor data yet.'};

            obj.OperationLabel = uilabel(obj.UIFigure);
            obj.OperationLabel.Position = [20 205 720 28];
            obj.OperationLabel.Text = 'CCTV: Unknown | Facial Recognition: Unknown';
            obj.OperationLabel.FontSize = 15;
            obj.OperationLabel.FontWeight = 'bold';
            obj.OperationLabel.FontColor = [1 1 1];

            notificationTitle = uilabel(obj.UIFigure);
            notificationTitle.Position = [20 170 300 22];
            notificationTitle.Text = 'Notifications';
            notificationTitle.FontSize = 15;
            notificationTitle.FontWeight = 'bold';
            notificationTitle.FontColor = [1 1 1];

            obj.NotificationTextArea = uitextarea(obj.UIFigure);
            obj.NotificationTextArea.Position = [20 95 720 75];
            obj.NotificationTextArea.Editable = 'off';
            obj.NotificationTextArea.FontSize = 13;
            obj.NotificationTextArea.Value = {'No notifications yet.'};

            eventTitle = uilabel(obj.UIFigure);
            eventTitle.Position = [20 60 300 22];
            eventTitle.Text = 'Event Log';
            eventTitle.FontSize = 15;
            eventTitle.FontWeight = 'bold';
            eventTitle.FontColor = [1 1 1];

            obj.EventLogTextArea = uitextarea(obj.UIFigure);
            obj.EventLogTextArea.Position = [20 15 720 45];
            obj.EventLogTextArea.Editable = 'off';
            obj.EventLogTextArea.FontSize = 12;
            obj.EventLogTextArea.Value = {'No event log displayed yet.'};

            drawnow;
        end

        function setStatus(obj, msg)
            obj.statusMessage = string(msg);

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
                obj.showNormalStatus(msg);
            end
        end

        function showNormalStatus(obj, msg)
            obj.statusMessage = string(msg);

            if isvalid(obj.UIFigure)
                obj.UIFigure.Color = [0 0 0];
                obj.TitleLabel.Text = 'Burglar Alarm Client - System Monitor';
                obj.TitleLabel.FontColor = [1 1 1];

                obj.StatusLabel.Text = "Status: " + string(msg);
                obj.StatusLabel.FontColor = [0 0.8 0];

                obj.InstructionLabel.Text = "Instruction: No alarm active";
                obj.InstructionLabel.FontColor = [1 1 1];

                drawnow;
            end

            fprintf('\n------------------------------------------\n');
            fprintf('UI Display [NORMAL]\n');
            fprintf('MESSAGE: %s\n', obj.statusMessage);
            fprintf('FONT SIZE: %d\n', obj.fontSize);
            fprintf('FONT MODE: %s\n', obj.fontSizeMode);
            fprintf('TEXT COLOR: %s\n', obj.fontColor);
            fprintf('BACKGROUND: %s\n', obj.backgroundColor);
            fprintf('------------------------------------------\n\n');
        end

        function setAlarmStatus(obj, msg)
            obj.statusMessage = string(msg);

            if isvalid(obj.UIFigure)
                obj.UIFigure.Color = [1.0 0.82 0.82];

                obj.TitleLabel.Text = 'ALARM ACTIVE';
                obj.TitleLabel.FontColor = [1 0 0];

                obj.StatusLabel.Text = "ALERT: " + string(msg);
                obj.StatusLabel.FontColor = [1 0 0];

                obj.InstructionLabel.Text = ...
                    'Instruction: Enter 4-digit PIN to disable/unlock the system. If this is a false alarm, contact the administrator.';
                obj.InstructionLabel.FontColor = [0.5 0 0];

                drawnow;
            end

            fprintf('\n##########################################\n');
            fprintf('!!! UI STATUS: RED / ALARM ACTIVE !!!\n');
            fprintf('MESSAGE: %s\n', obj.statusMessage);
            fprintf('INSTRUCTION: Enter 4-digit PIN to disable/unlock the system.\n');
            fprintf('If this is a false alarm, contact the administrator.\n');
            fprintf('##########################################\n\n');
        end

        function displaySensorList(obj, sensorStatusList)
            if isempty(sensorStatusList)
                displayLines = "No sensor data available.";
            else
                displayLines = string(sensorStatusList);
            end

            if isvalid(obj.UIFigure)
                obj.SensorTextArea.Value = cellstr(displayLines);
                drawnow;
            end

            fprintf('\n========== SENSOR / ACTUATOR STATUS LIST ==========\n');

            for i = 1:length(displayLines)
                fprintf('%s\n', displayLines(i));
            end

            fprintf('===================================================\n\n');
        end

        function displayOperationStatus(obj, cctvStatus, faceStatus)
            if cctvStatus
                cctvText = "CCTV: IN OPERATION";
            else
                cctvText = "CCTV: NOT IN OPERATION";
            end

            if faceStatus
                faceText = "Facial Recognition: IN OPERATION";
            else
                faceText = "Facial Recognition: NOT IN OPERATION";
            end

            operationText = cctvText + " | " + faceText;

            if isvalid(obj.UIFigure)
                obj.OperationLabel.Text = operationText;

                if cctvStatus && faceStatus
                    obj.OperationLabel.FontColor = [0 0.8 0];
                else
                    obj.OperationLabel.FontColor = [1 0 0];
                end

                drawnow;
            end

            fprintf('\n========== OPERATION STATUS ==========\n');
            fprintf('%s\n', cctvText);
            fprintf('%s\n', faceText);
            fprintf('======================================\n\n');
        end

        function showNotification(obj, msg)
            msg = string(msg);

            if isvalid(obj.UIFigure)
                oldValue = string(obj.NotificationTextArea.Value);

                if length(oldValue) == 1 && oldValue(1) == "No notifications yet."
                    newValue = msg;
                else
                    newValue = [oldValue; msg];
                end

                obj.NotificationTextArea.Value = cellstr(newValue);
                drawnow;
            end

            fprintf('\n**************** NOTIFICATION ****************\n');
            fprintf('%s\n', msg);
            fprintf('**********************************************\n\n');
        end

        function displayNotifications(obj, notificationLog)
            if isempty(notificationLog)
                displayLines = "No notifications.";
            else
                displayLines = string(notificationLog);
            end

            if isvalid(obj.UIFigure)
                obj.NotificationTextArea.Value = cellstr(displayLines);
                drawnow;
            end

            fprintf('\n============== NOTIFICATION LOG ==============\n');

            for i = 1:length(displayLines)
                fprintf('%s\n', displayLines(i));
            end

            fprintf('==============================================\n\n');
        end

        function displayEventLog(obj, eventLog)
            if isempty(eventLog)
                displayLines = "No event logs.";
            else
                displayLines = string(eventLog);
            end

            if isvalid(obj.UIFigure)
                obj.EventLogTextArea.Value = cellstr(displayLines);
                drawnow;
            end

            fprintf('\n================ EVENT LOG ===================\n');

            for i = 1:length(displayLines)
                fprintf('%s\n', displayLines(i));
            end

            fprintf('==============================================\n\n');
        end

        function setFontSizeMode(obj, mode)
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

            obj.applyFontSizeToGUI();

            fprintf('Accessibility: Font size mode set to %s, size = %d.\n', ...
                obj.fontSizeMode, obj.fontSize);
        end

        function setExactFontSize(obj, sizeValue)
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

            obj.applyFontSizeToGUI();

            fprintf('Accessibility: Exact font size set to %d.\n', obj.fontSize);
        end

        function applyFontSizeToGUI(obj)
            if isvalid(obj.UIFigure)
                obj.StatusLabel.FontSize = obj.fontSize;
                obj.InstructionLabel.FontSize = max(obj.fontSize - 4, 12);
                obj.SensorTextArea.FontSize = max(obj.fontSize - 5, 11);
                obj.OperationLabel.FontSize = max(obj.fontSize - 3, 12);
                obj.NotificationTextArea.FontSize = max(obj.fontSize - 5, 11);
                obj.EventLogTextArea.FontSize = max(obj.fontSize - 6, 10);
                drawnow;
            end
        end

        function setHighContrastTheme(obj)
            obj.fontColor = "White";
            obj.backgroundColor = "Black";
            obj.highContrastEnabled = true;

            if isvalid(obj.UIFigure)
                obj.UIFigure.Color = [0 0 0];
                obj.TitleLabel.FontColor = [1 1 1];
                obj.InstructionLabel.FontColor = [1 1 1];
                drawnow;
            end

            fprintf('Accessibility: High contrast theme applied. White text on black background.\n');
        end

        function setLightTheme(obj)
            obj.fontColor = "Black";
            obj.backgroundColor = "White";
            obj.highContrastEnabled = true;

            if isvalid(obj.UIFigure)
                obj.UIFigure.Color = [1 1 1];
                obj.TitleLabel.FontColor = [0 0 0];
                obj.InstructionLabel.FontColor = [0 0 0];
                drawnow;
            end

            fprintf('Accessibility: Light high contrast theme applied. Black text on white background.\n');
        end

        function showConsentStatus(obj, dataDownloadEnabled, eventRecordingConsent, biometricDataConsent)
            consentLines = [
                "Data download enabled: " + string(dataDownloadEnabled)
                "Event recording storage consent: " + string(eventRecordingConsent)
                "Biometric data storage consent: " + string(biometricDataConsent)
            ];

            obj.showNotification("Consent status updated.");
            obj.displayEventLog(consentLines);

            fprintf('\n============== USER CONSENT STATUS ==============\n');
            fprintf('Data download enabled: %s\n', string(dataDownloadEnabled));
            fprintf('Event recording storage consent: %s\n', string(eventRecordingConsent));
            fprintf('Biometric data storage consent: %s\n', string(biometricDataConsent));
            fprintf('=================================================\n\n');
        end
    end
end