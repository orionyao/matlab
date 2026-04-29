classdef SerialReceiver % Class to receive serial data from the python bridge

    properties ( Access = public )
        serialPort; % The serial port object
    end

    properties ( Access = private )
        tcpClient;
        streamID;
    end
    
    methods ( Access = public )

        function obj = SerialReceiver(port, streamID) % Constructor to initialise the tcp client 
            disp("Attempting to connect to service with ID: " + streamID)
            obj.tcpClient = tcpclient("localhost", port);
            disp("Successfully connected to service with ID: " + streamID)
        
            obj.streamID = streamID;
        end

        function received = CheckForData(obj) % Checks if there is data to be read from the serial port
            received = obj.tcpClient.NumBytesAvailable > 0;
        end

        function data = Read(obj) % Reads the data from the serial port
            if obj.CheckForData()
                data = readline(obj.tcpClient);
            else
                data = "";
            end
        end

        function data = Write(obj, data) % Writes data to the serial port
            obj.tcpClient.writeline(data);
        end

    end

end