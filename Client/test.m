% Note: this is as the RECEIVER, you do not need to define a connection the the MCU because it can send data
% along the same port (e.g. client) with the code and the bridge will direct THAT to the MCU
% Running both of these ensures the connection will hold
ClientPort = SerialReceiver(5001, "CLI");
FRPort = SerialReceiver(5002, "FAC");

pause(1)
while true
    ClientPort.Write("FAC:test");
    
    while ( FRPort.CheckForData() == false )
        pause(1)
    end
    disp("Read in: " + FRPort.Read())
end