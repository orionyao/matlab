% Note: this is as the RECEIVER, you do not need to define a connection the the MCU because it can send data
% along the same port (e.g. client) with the code and the bridge will direct THAT to the MCU
% Running both of these ensures the connection will hold
ClientPort = SerialReceiver(5001, "CLI");
FRPort = SerialReceiver(5002, "FAC");

pause(3);

pinCheck = CheckPIN(ClientPort, 1234);
disp("Was PIN correct?: " + pinCheck);

pinCheck = CheckPIN(ClientPort, 6969);
disp("Was PIN correct?: " + pinCheck);

while true
    % UNCOMMENT FOR POLLING FROM MCU WITH RANDOM VALUE
    %CheckPollFromMCU(FRPort, randi(2)-1);

    % UNCOMMENT FOR DEACTIVATION/ACTIVATION TEST
    %Activation(ClientPort);

    % UNCOMMENT FOR SENSOR POLL
    %out = SensorPoll(ClientPort);
    %disp("Motion: " + out.MotionSensor + ", Lock: " + out.DoorLock);
    
    % UNCOMMENT FOR PIN UPDATE
    %UpdatePIN(ClientPort, 6969);

    % UNCOMMENT FOR PIN CHECK
    %pinCheck = CheckPIN(ClientPort, 1234);
    %disp("Was PIN correct?: " + pinCheck);

    pause(0.05);
end



function CheckPollFromMCU(port, output)
    arguments
        port SerialReceiver
        output int
    end

    while ( port.CheckForData() == false )
        pause(0.01);
    end
    response = port.Read();
    disp(response)

    if ( startsWith(response, "POLL") )
        response = "MCU:POLL:" + int2str(output);
        port.Write(response);
        disp("Written: " + response);
    end
end

function Activation(port)
    arguments
        port SerialReceiver
    end

    port.Write("MCU:DISARM");
    pause(5); % Wait the  disarm command
    port.Write("MCU:ARM");
    pause(5); % Let the system arm and wait the correct grace period
end

function vals = SensorPoll(port)
    arguments
        port SerialReceiver
    end
    
    vals = struct(); % init
    
    % Send the poll request to the MCU
    pollMessage = "MCU:POLL:SENSOR";
    port.Write(pollMessage);

    % Wait for a response from the MCU every 10ms
    while ( port.CheckForData() == false )
        pause(0.01);
    end

    % Process the response, e.g.
    % SENSORPOLL:MotionSensor-true,DoorLock-false
    response = port.Read();
    disp("Received: " + response);

    splitResponse = split(response, ':'); % Take out the SENSORPOLL part
    components = split(splitResponse(2), ','); % Split out the two sensor values
    
    for component = components'
        splitComponent = split(component, '-');
        sensorID = splitComponent(1);
        sensorValue = splitComponent(2);
        sensorValueBool = strip(sensorValue) == "true";

        vals.(sensorID) = sensorValueBool;
    end

end

function pinCorrect = CheckPIN(port, pin)
    arguments
        port SerialReceiver
        pin int16
    end

    % Send the message to the MCU checking the PIN
    message = "MCU:PIN:CHECK:" + pin;
    port.Write(message);
    
    % Wait for the data to return
    while ( port.CheckForData == false )
        pause(0.01);
    end

    % Process the message if it was  true or false
    message = port.Read();
    splitMessage = split(message, ':');
    disp(splitMessage(3));
    pinCorrect = strip(splitMessage(3)) == "true";
end

function UpdatePIN(port, pin)
    arguments
        port SerialReceiver
        pin int16
    end

    message = "MCU:PIN:UPDATE:" + pin;
    port.Write(message);
end