% Note: this is as the RECEIVER, you do not need to define a connection the the MCU because it can send data
% along the same port (e.g. client) with the code and the bridge will direct THAT to the MCU
% Running both of these ensures the connection will hold
ClientPort = SerialReceiver(5001, "CLI");
FRPort = SerialReceiver(5002, "FAC");

pause(1)

while true
    
    while ( FRPort.CheckForData() == false )
        pause(0.01)
    end
    response = FRPort.Read();
    disp(response)

    if ( startsWith(response, "POLL") )
        randChange = randi(2)-1;
        response = "MCU:POLL:" + int2str(randChange);
        FRPort.Write(response);
        disp("Written" + response);
    end

end