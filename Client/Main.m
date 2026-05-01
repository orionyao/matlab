classdef Main < handle
    % MAIN: Optimized controller for Burglar Alarm System
    % Integrates UI, Sensors, and PIN Service as per Ryan's instructions.

    properties
        ui                  % Instance of UIControl
        sensors             % Array of Sensor objects
        systemState         % "ARMED", "DISARMED", "LOCKED"
        inactivityTimer     % 30s timeout timer
        clientPort          % Port for CLIENT
    end

    methods
        function obj = Main()
            % Initialization
            obj.ui = UIControl();
            obj.systemState = "DISARMED";
            
            % Initialize sensors (e.g., 2 sensors for now)
            obj.sensors = [Sensor(1), Sensor(2)];
            
            % Setup Inactivity Timer (30s)
            obj.inactivityTimer = timer('Name', 'InactivityTimer', ...
                'ExecutionMode', 'fixedSpacing', ...
                'Period', 30, ...
                'TimerFcn', @(~,~)obj.handleInactivityTimeout());
            
            fprintf('Main Client successfully initialized.\n');
            obj.clientPort = SerialReceiver(5001, "CLI");
            pause(0.01);
            obj.requestPIN();
        end

        function pollSensors(obj)
            % POLLING LOGIC
            % Ryan's Instruction: If no Arduino, return true/skip read-write.
            
            % --- SKIP HARDWARE CHECK (BYPASS) ---
            return; % Returns true implicitly or stops execution here
            
            % Real logic below (currently bypassed)
            for s = obj.sensors
                s.readData();
            end
        end

        function requestPIN(obj)
            obj.systemState = "LOCKED";
            obj.ui.setStatus("System Locked - Enter PIN");

            pin = PIN(obj.clientPort);
            result = pin.show();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Disarmed");
            else
                obj.ui.setStatus("Access Denied");
            end
        end

        function handleInactivityTimeout(obj)
            fprintf('Inactivity detected. Locking system...\n');

            obj.systemState = "LOCKED";
            obj.ui.setStatus("System Locked");

            result = obj.requestPIN();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Unlocked");
            end
        end
        
        function disarmSystem(obj)
            result = obj.requestPIN();

            if result
                obj.systemState = "DISARMED";
                obj.ui.setStatus("System Disarmed");
            else
                obj.ui.setStatus("Access Denied");
            end
        end
    end
end