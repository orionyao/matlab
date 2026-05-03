classdef PIN < handle
    % PIN: PIN entry popup for the burglar alarm client.
    %
    % This class supports both:
    % 1. Bridge communication mode:
    %    Sends PIN check messages through SerialReceiver.
    %
    % 2. Simulation mode:
    %    If no bridge/clientPort is available, it checks the PIN locally.
    %
    % Bridge message format follows the test.m example:
    %   MCU:PIN:CHECK:<pin>
    %
    % The returned bridge response is expected to contain true/false.

    properties
        enteredPIN string = ""
        maxAttempts = 5
        attemptCount = 0
        isLocked = false
        lockoutEndTime datetime
        isAuthenticated = false

        clientPort = []
        defaultPIN string = "1234"

        fig
        displayField
    end

    methods
        function obj = PIN(clientPort)
            % Constructor.
            % If clientPort is provided, bridge mode will be attempted.
            % If not, simulation mode will be used.

            if nargin > 0
                obj.clientPort = clientPort;
            else
                obj.clientPort = [];
            end
        end

        %% SHOW PIN POPUP
        function result = show(obj)
            obj.enteredPIN = "";
            obj.isAuthenticated = false;

            obj.fig = uifigure( ...
                'Name', 'Enter PIN', ...
                'Position', [600 300 260 420], ...
                'WindowStyle', 'modal');

            % Display field
            obj.displayField = uieditfield(obj.fig, 'text', ...
                'Position', [30 370 200 30], ...
                'Editable', 'off');

            % Keypad layout
            nums = [1 2 3; 4 5 6; 7 8 9; -1 0 -2];

            for i = 1:4
                for j = 1:3
                    val = nums(i,j);

                    if val == -1
                        txt = 'Clear';
                    elseif val == -2
                        txt = 'Enter';
                    else
                        txt = num2str(val);
                    end

                    uibutton(obj.fig, ...
                        'Text', txt, ...
                        'Position', [30+(j-1)*70, 370-i*60, 60, 50], ...
                        'ButtonPushedFcn', @(~,~)obj.handleButton(val));
                end
            end

            % Forgot PIN button
            uibutton(obj.fig, ...
                'Text', 'Forgot PIN', ...
                'Position', [30 30 200 40], ...
                'ButtonPushedFcn', @(~,~)obj.forgotPIN());

            uiwait(obj.fig);
            result = obj.isAuthenticated;
        end

        %% BUTTON HANDLER
        function handleButton(obj, val)
            if obj.checkLockout()
                obj.displayField.Value = "LOCKED";
                return;
            end

            if val == -1
                obj.clearPIN();

            elseif val == -2
                obj.validatePIN(obj.enteredPIN);

            else
                obj.inputDigit(num2str(val));
            end
        end

        %% INPUT
        function inputDigit(obj, digit)
            obj.enteredPIN = obj.enteredPIN + digit;
            obj.displayField.Value = repmat('*', 1, strlength(obj.enteredPIN));
        end

        %% CLEAR
        function clearPIN(obj)
            obj.enteredPIN = "";
            obj.displayField.Value = "";
        end

        %% VALIDATE PIN
        function validatePIN(obj, input)
            if obj.checkLockout()
                obj.displayField.Value = "LOCKED";
                return;
            end

            obj.sendPINToMCU(input);
            result = obj.receiveValidationResult();

            if result
                obj.isAuthenticated = true;
                obj.attemptCount = 0;

                if isvalid(obj.fig)
                    uiresume(obj.fig);
                    delete(obj.fig);
                end

            else
                obj.attemptCount = obj.attemptCount + 1;
                obj.displayField.Value = "ERROR";

                if obj.attemptCount >= obj.maxAttempts
                    obj.startLockout();
                    obj.displayField.Value = "LOCKED";
                end
            end
        end

        %% FORGOT PIN BUTTON
        function forgotPIN(obj)
            prompt = {'Enter new PIN:'};
            title = 'Reset PIN';
            dims = [1 35];
            answer = inputdlg(prompt, title, dims);

            if isempty(answer)
                return;
            end

            newPIN = string(answer{1});

            obj.sendUpdateToMCU(newPIN);
            obj.displayField.Value = "PIN RESET";
        end

        %% SEND PIN CHECK
        function sendPINToMCU(obj, pin)
            % Sends PIN check request to the MCU through the bridge.
            % If bridge is unavailable, simulation mode is used.

            pin = string(pin);

            if obj.hasValidClientPort()
                msg = "MCU:PIN:CHECK:" + pin;

                try
                    obj.clientPort.Write(msg);
                    fprintf("Written: %s\n", msg);
                catch ME
                    fprintf("Bridge write failed. Using simulation mode. Reason: %s\n", ME.message);
                end
            else
                fprintf("SIMULATION MODE: No valid clientPort. Checking PIN locally.\n");
            end
        end

        %% SEND PIN UPDATE
        function sendUpdateToMCU(obj, pin)
            % Sends PIN update request to the MCU.
            % If bridge is unavailable, update the local simulation PIN.

            pin = string(pin);

            if obj.hasValidClientPort()
                msg = "MCU:PIN:UPDATE:" + pin;

                try
                    obj.clientPort.Write(msg);
                    fprintf("Written: %s\n", msg);
                catch ME
                    fprintf("Bridge PIN update failed. Reason: %s\n", ME.message);
                end
            else
                obj.defaultPIN = pin;
                fprintf("SIMULATION MODE: Default PIN updated locally to %s\n", pin);
            end
        end

        %% RECEIVE VALIDATION RESULT
        function result = receiveValidationResult(obj)
            % Receives true/false PIN validation result.
            %
            % Supports bridge response formats such as:
            %   MCU:PIN:true
            %   CLI:PIN:CHECK:true
            %   PIN:true
            %   true
            %
            % If no bridge is available, it checks the entered PIN locally.

            result = false;

            if obj.hasValidClientPort()
                timeoutSeconds = 5;
                startTime = tic;

                while toc(startTime) < timeoutSeconds
                    try
                        if obj.clientPort.CheckForData()
                            response = string(obj.clientPort.Read());
                            response = strip(response);

                            fprintf("Received: %s\n", response);

                            result = obj.parseBooleanResponse(response);
                            return;
                        end
                    catch ME
                        fprintf("Bridge read failed. Reason: %s\n", ME.message);
                        result = false;
                        return;
                    end

                    pause(0.01);
                end

                fprintf("PIN validation timed out waiting for bridge response.\n");
                result = false;

            else
                % Simulation fallback:
                % Accept 1234 by default, or the value set through Forgot PIN.
                result = string(obj.enteredPIN) == obj.defaultPIN;

                fprintf("SIMULATION MODE: PIN entered = %s, result = %s\n", ...
                    string(obj.enteredPIN), string(result));
            end
        end

        %% PARSE BRIDGE TRUE/FALSE RESPONSE
        function result = parseBooleanResponse(~, response)
            % Extracts true/false from the bridge response.

            response = lower(strip(string(response)));

            % Direct response: "true" or "false"
            if response == "true"
                result = true;
                return;
            elseif response == "false"
                result = false;
                return;
            end

            % Colon-separated response.
            parts = split(response, ":");
            lastPart = strip(parts(end));

            if lastPart == "true"
                result = true;
            else
                result = false;
            end
        end

        %% CHECK VALID CLIENT PORT
        function valid = hasValidClientPort(obj)
            % Checks whether clientPort is a usable SerialReceiver object.

            valid = false;

            try
                valid = ~isempty(obj.clientPort) && ...
                        isobject(obj.clientPort) && ...
                        ismethod(obj.clientPort, "Write") && ...
                        ismethod(obj.clientPort, "Read") && ...
                        ismethod(obj.clientPort, "CheckForData");
            catch
                valid = false;
            end
        end

        %% LOCKOUT
        function startLockout(obj)
            obj.isLocked = true;
            obj.lockoutEndTime = datetime('now') + seconds(60);
            obj.displayField.Value = "LOCKED";
        end

        function locked = checkLockout(obj)
            if obj.isLocked && datetime('now') < obj.lockoutEndTime
                locked = true;
            else
                obj.isLocked = false;
                locked = false;
            end
        end
    end
end