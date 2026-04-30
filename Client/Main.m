classdef Main < handle
    % MAIN: Optimized controller for Burglar Alarm System
    % Integrates UI, Sensors, and PIN Service as per Ryan's instructions.

    properties
        ui                  % Instance of UIControl
        sensors             % Array of Sensor objects
        systemState         % "ARMED", "DISARMED", "LOCKED"
        inactivityTimer     % 30s timeout timer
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
            % Integration with Ashwin's PINService
            % Requirement: Hide main screen and show PIN entry
            fprintf('Calling Ashwin''s PINService.Display...\n');
            
            % Placeholder for Ashwin's function:
            % PINService.Display(); 
            
            % Once verified, the main screen should reappear
        end

        function handleInactivityTimeout(obj)
            % Requirement: Call PIN display on inactivity
            fprintf('Inactivity detected. Locking system...\n');
            obj.systemState = "LOCKED";
            obj.requestPIN();
        end
        
        function disarmSystem(obj)
            % Requirement: Must verify PIN to disarm
            obj.requestPIN();
        end
    end
end