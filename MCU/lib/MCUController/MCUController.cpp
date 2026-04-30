#include ".\MCUController.h"

MCUController::MCUController(int pin_doorLock, int pin_motionSensor, int pin_buzzer, int pin_solenoid, int pin_led)
    : stream(), lock(pin_solenoid, "Solenoid"), alarm(pin_buzzer, "Alarm"), led(pin_led, "LED"), pinService()
{
    /*  Initialise all values */
    alarmState = false; // Alarm is initially not sounding

    // Sensors
    Sensor doorLock     = Sensor(pin_doorLock, "DoorLock");
    Sensor motionSensor = Sensor(pin_motionSensor, "MotionSensor");
    sensors[0]          = doorLock;
    sensors[1]          = motionSensor;



    // Actuators
    // lock and alarm initialized in member initializer list
    // PIN Service is initialised by default.
};

void MCUController::Main(){
    bool facialRecognitionTriggered = false;
    bool sensorTriggered = PollSensors();
    
    // Firstly, check if there are any messages sent to the MCU
    if ( stream.CheckReadyForMessage() ){
        String message = stream.Read();

        // If the message is a poll response from the facial recognition then process the response
        if ( message.startsWith("POLL:") ){
            message.remove(0, 5); // Remove the "POLL:" part of the message to get the response
            if ( message == "1" ){ // If the response is that the person is authorised then return false to indicate the alarm should not be sounded
                facialRecognitionTriggered = true;
            }
            else if ( message == "0" ){ // If the response is that the person is not authorised then return true to indicate the alarm should be sounded
                facialRecognitionTriggered = false;
            }
        }

        else if ( message.startsWith("PIN:")){
            message.remove(0, 4); // Remove the "PIN:" part of the message to get the PIN
            char pinAttempt[4] = { message.charAt(0), message.charAt(1), message.charAt(2), message.charAt(3) }; // Convert the PIN attempt into a char array

            if ( MCUController::pinService.CheckPIN(pinAttempt) ){
                stream.Write("PIN:TRUE"); // Send a success message back to the client
            }
            else {
                stream.Write("PIN:FALSE"); // Send a failure message back to the client
            }
        }
    } 
    
    // If either the sensors or facial recognition are triggered then sound the alarm
    if ( sensorTriggered || facialRecognitionTriggered ){
        alarmState = true;
        AlarmSequence(); 
    }
    else{
        led.Deactivate();
        alarmState = false; //TEMP
    }

    if ( alarmState == false ){
        stream.Write("FAC:POLL"); // Send a poll request to the facial recognition to check if it has detected anything
    }


}

bool MCUController::PollSensors(){
    // Iterate through the sensors and if one of them is triggered then return true to indicate the alarm should be sounded
    for ( Sensor sensor : sensors ){
        if ( sensor.ReadState() ){
            return true;
        }
    }
    return false;
}

void MCUController::AlarmSequence(){
    int alarmFrequency = 1000; // Set the alarm frequency to 1000 Hz (can be changed if needed)

    // Turn on the LED and Alarm  
    led.Activate(); //temp?
    alarm.Activate(alarmFrequency); 

    // Send a notification to the client that the alarm has been triggered
    Notification alarmNotification = Notification("Alarm has been triggered!", "WARNING"); 
    alarmNotification.SendNotification(stream); 
}
