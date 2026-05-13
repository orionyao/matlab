classdef PINService < handle
    % PIN: PIN entry popup for the burglar alarm client.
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

        clientPort = []
        defaultPIN string = "1234"

        fig
        displayField
    end

    methods
        function obj = PINService(clientPort)
            obj.clientPort = clientPort;
        end

        %% SHOW PIN POPUP
        function result = Display(obj)
            obj.enteredPIN = "";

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
                'ButtonPushedFcn', @(~,~)obj.ForgotPIN());

            uiwait(obj.fig); % wait for the object to close and suspend execution until then

        end

        %% BUTTON HANDLER
        function handleButton(obj, val)
            if val == -1
                obj.ClearPIN();

            elseif val == -2
                obj.ValidatePIN(obj.enteredPIN);

            else
                obj.InputDigit(num2str(val));
            end
        end

        %% INPUT
        function InputDigit(obj, digit)
            obj.enteredPIN = obj.enteredPIN + digit;
            obj.displayField.Value = repmat('*', 1, strlength(obj.enteredPIN));
        end

        %% CLEAR
        function ClearPIN(obj)
            obj.enteredPIN = "";
            obj.displayField.Value = "";
        end

        %% VALIDATE PIN
        function ValidatePIN(obj, input)
            result = obj.CheckPIN(input);

            if result
                obj.attemptCount = 0;

                if isvalid(obj.fig)
                    uiresume(obj.fig);
                    delete(obj.fig);
                end

            else
                obj.attemptCount = obj.attemptCount + 1;
                obj.displayField.Value = "ERROR";

                if obj.attemptCount >= obj.maxAttempts
                    obj.StartLockout();
                    obj.displayField.Value = "LOCKED";
                end
            end
        end

        %% FORGOT PIN BUTTON
        function ForgotPIN(obj)
            prompt = {'Enter new PIN:'};
            title = 'Reset PIN';
            dims = [1 35];
            answer = inputdlg(prompt, title, dims);

            if isempty(answer)
                return;
            end

            newPIN = string(answer{1});
            msg = "MCU:PIN:UPDATE:" + newPIN;
            obj.clientPort.Write(msg);
            
            obj.defaultPIN = newPIN;
            obj.displayField.Value = "PIN RESET";
        end

        %% SEND PIN CHECK
        function result = CheckPIN(obj, pin)
            % Sends PIN check request to the MCU through the bridge.
            msg = "MCU:PIN:CHECK:" + pin;

            obj.clientPort.Write(msg);
            
            while ( obj.clientPort.CheckForData() == false )
                pause(0.01);
            end

            response = obj.clientPort.Read();
            splitResponse = split(response, ':');
            result = strip(splitResponse(3)) == "true";
        end

        %% LOCKOUT
        function StartLockout(obj)
            obj.isLocked = true;
            obj.lockoutEndTime = datetime('now') + seconds(60);
            obj.displayField.Value = "LOCKED";
            warndlg("Too many incorrect attempts. Please wait 60 seconds.", "Locked Out", "modal");
        end

        function locked = CheckLockout(obj)
            if obj.isLocked && datetime('now') < obj.lockoutEndTime
                locked = true;
                warndlg("Still locked out. Please wait a further " + datetime('now') - obj.lockoutEndTime + " seconds.", "Locked Out", "modal");
            else
                obj.isLocked = false;
                locked = false;
                warndlg("Lockout lifted. You may try entering the PIN again.", "Lockout Ended", "modal");
            end
        end

    end
end