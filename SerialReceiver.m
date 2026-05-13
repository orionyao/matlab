classdef SerialReceiver % Class to receive serial data from the python bridge

    properties ( Access = public )
        serialPort; % The serial port object
    end

    properties ( Access = private )
        tcpClient;
        streamID;
    end
    
    methods ( Access = public )
        %% Constructor method passing in the identifier of the connection
        function obj = SerialReceiver(port, streamID) % Constructor to initialise the tcp client 
            disp("Attempting to connect to service with ID: " + streamID)
            obj.tcpClient = tcpclient("localhost", port);
            disp("Successfully connected to service with ID: " + streamID)
        
            obj.streamID = streamID;
        end
        
        %% Function to check if there is any data to receive TRUE otherwise FALSE
        function received = CheckForData(obj) % Checks if there is data to be read from the serial port
            received = obj.tcpClient.NumBytesAvailable > 0;
        end
        
        %% Reading data from the stream, returns the data
        function data = Read(obj) % Reads the data from the serial port
            if obj.CheckForData()
                data = strip(readline(obj.tcpClient)); % Strip removes the newline character
            else
                data = "";
            end
        end
        
        %% Writes data to the stream, passes in the data to write
        function data = Write(obj, data) % Writes data to the serial port
            obj.tcpClient.writeline(data);
        end
        
        %% Function to wait until data was received, returns TRUE if it successfully has data, otherwise FALSE if it timed out
        % waitTime: how long to wait between each tick
        % maxTime: the maximum time until the loop will break to prevent
        % infinite loop
        function success = TryWaitForData(obj, waitTime, maxTime)
            elapsedTime = 0;
            success = false;

            while ( obj.CheckForData() == false && elapsedTime < maxTime )
                pause(waitTime);
                elapsedTime = elapsedTime + waitTime;
            end
            
            % Display a message if the loop had to break 
            if elapsedTime > maxTime
                disp("Elapsed time " + elapsedTime + " took greater than the" + ...
                    "allowed time, " + maxTime);
            else
                success = true;
            end
        end

    end

end