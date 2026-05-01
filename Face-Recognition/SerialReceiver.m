classdef SerialReceiver
    % SerialReceiver  Receive and send bridge-routed serial data over TCP.

    properties (Access = public)
        serialPort;
    end

    properties (Access = private)
        tcpClient;
        streamID;
    end

    methods (Access = public)
        function obj = SerialReceiver(port, streamID)
            disp("Attempting to connect to service with ID: " + streamID);
            obj.tcpClient = tcpclient("localhost", port);
            disp("Successfully connected to service with ID: " + streamID);

            obj.streamID = streamID;
        end

        function received = CheckForData(obj)
            received = obj.tcpClient.NumBytesAvailable > 0;
        end

        function data = Read(obj)
            if obj.CheckForData()
                data = readline(obj.tcpClient);
            else
                data = "";
            end
        end

        function Write(obj, data)
            obj.tcpClient.writeline(data);
        end
    end
end
