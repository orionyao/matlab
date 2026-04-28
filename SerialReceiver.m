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
            obj.tcpClient = tcpclient("localhost", port);
            obj.streamID = streamID;
        end

        function received = CheckForData(obj) % Checks if there is data to be read from the serial port
            received = obj.tcpClient.NumBytesAvailable > 0;
        end

        function data = ReadData(obj) % Reads the data from the serial port
            if obj.CheckForData()
                data = readline(obj.tcpClient);
            else
                data = "";
            end
        end

        function data = WriteData(obj, data) % Writes data to the serial port
            obj.tcpClient.writeline( obj.streamID + ":" + data);
        end

    end

end