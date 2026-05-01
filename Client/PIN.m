classdef PIN < handle
    properties
        enteredPIN string = ""
        maxAttempts = 5
        attemptCount = 0
        isLocked = false
        lockoutEndTime datetime
        isAuthenticated = false

        fig
        displayField
    end

    methods
        function obj = PIN()
        end

        %% 🔹 SHOW PIN POPUP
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

            % 🔥 FORGOT PIN BUTTON
            uibutton(obj.fig, ...
                'Text', 'Forgot PIN', ...
                'Position', [30 30 200 40], ...
                'ButtonPushedFcn', @(~,~)obj.forgotPIN());

            uiwait(obj.fig); % block until done
            result = obj.isAuthenticated;
        end

        %% 🔹 BUTTON HANDLER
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

        %% 🔹 INPUT
        function inputDigit(obj, digit)
            obj.enteredPIN = obj.enteredPIN + digit;
            obj.displayField.Value = repmat('*',1,strlength(obj.enteredPIN));
        end

        %% 🔹 CLEAR
        function clearPIN(obj)
            obj.enteredPIN = "";
            obj.displayField.Value = "";
        end

        %% 🔹 VALIDATE (MCU)
        function validatePIN(obj, input)

            obj.sendPINToMCU(input);
            result = obj.receiveValidationResult();

            if result
                obj.isAuthenticated = true;
                obj.attemptCount = 0;

                uiresume(obj.fig);
                delete(obj.fig);

            else
                obj.attemptCount = obj.attemptCount + 1;
                obj.displayField.Value = "ERROR";

                if obj.attemptCount >= obj.maxAttempts
                    obj.startLockout();
                end
            end
        end

        %% 🔹 FORGOT PIN FLOW
        function forgotPIN(obj)

            prompt = {'Enter new PIN:'};
            title = 'Reset PIN';
            dims = [1 35];
            answer = inputdlg(prompt, title, dims);

            if isempty(answer)
                return;
            end

            newPIN = answer{1};

            obj.sendUpdateToMCU(newPIN);
            obj.displayField.Value = "PIN RESET";
        end

        %% 🔹 MCU SEND
        function sendPINToMCU(~, pin)
            fprintf("MCU:PIN:CHECK:%s\n", pin);
        end

        function sendUpdateToMCU(~, pin)
            fprintf("MCU:PIN:UPDATE:%s\n", pin);
        end

        %% 🔹 MCU RECEIVE (SIMULATION)
        function result = receiveValidationResult(~)
            result = rand() > 0.5; % simulate
        end

        %% 🔹 LOCKOUT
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