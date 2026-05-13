#include ".\MCUController.h"

int maxIters = 2/0.02; // Sensor poll every 2 seconds compensating the delay from main
int iters = 0;

MCUController::MCUController(int pin_doorLock, int pin_motionSensor, int pin_buzzer, int pin_solenoid, int pin_led)
    : stream(), lock(pin_solenoid, "Solenoid"), alarm(pin_buzzer, "Buzzer"), led(pin_led, "LED"), pinService()
{   
    /*  Initialise all values */
    alarmState = false; // Alarm is initially not sounding
    armed = true;
    alarmStartTime = -1;
    armedStartTime = -1;

    Sensor doorLock = Sensor(pin_doorLock, "DoorLock");
    Sensor motionSensor = Sensor(pin_motionSensor, "MotionSensor");
    sensors[0] = doorLock;    
    sensors[1] = motionSensor;
};

void MCUController::Main(){
    bool facialRecognitionTriggered = false;
    bool sensorTriggered = PollSensors();
    
    // Firstly, check if there are any messages sent to the MCU
    if ( stream.CheckReadyForMessage() )
    {
        String message = stream.Read();

        // If the message is a poll response from the facial recognition then process the response
        if ( message.startsWith("POLL:") ){
            message.remove(0,5); // Remove the "POLL:" part of the message 

            if ( message.startsWith("FAC:") ){
                message.remove(0,4); // Remove the "FAC:" part of the message 

                if ( message == "1" ){ 
                    facialRecognitionTriggered = true;
                }
                else if ( message == "0" ){ 
                    facialRecognitionTriggered = false;
                }   
            }

            else if ( message.startsWith("SENSOR") ){
                message.remove(0,7); // Removes the "SENSOR:" part of the message

                String motionState = sensors[1].ReadState() ? "true" : "false";
                String doorLockState = sensors[0].ReadState() ? "true" : "false";

                String motionStatus = sensors[1].GetID() + "-" + motionState;
                String doorLockStatus = sensors[0].GetID() + "-" + doorLockState;

                stream.Write("CLI:POLL:SENSOR:" + motionStatus + "," + doorLockStatus);
            }

            else if ( message.startsWith("ACTUATOR")){
                message.remove(0,9); // Removes the ACTUATOR part of the message

                String buzzerState = alarm.GetState() ? "true" : "false";
                String lockState = lock.GetState() ? "true" : "false";

                String buzzerStatus = alarm.GetID() + "-" + buzzerState;
                String lockStatus = lock.GetID() + "-" + lockState;

                stream.Write("CLI:POLL:ACTUATOR:" + buzzerStatus + "," + lockStatus);

            }

            else if ( message.startsWith("ARMED") ){
                String armedState = armed ? "true" : "false";
                stream.Write("CLI:ARMED:" + armedState);
            }

        }

        else if ( message.startsWith("PIN:")){
            message.remove(0,4); // Remove the "PIN:" part of the message 
            
            // Check if the PIN is correct then inform the client if it is successful or not
            if ( message.startsWith("CHECK:")){
                message.remove(0,6); // Removes the "CHECK:" part of the message 

                 // Convert the PIN attempt into a char array and check if it is successful or not
                char pinAttempt[4] = { message.charAt(0), message.charAt(1), message.charAt(2), message.charAt(3) };

                if ( MCUController::pinService.CheckPIN(pinAttempt) ){
                    stream.Write("CLI:PIN:CHECK:true"); // Send a success message back to the client
                }
                else {
                    stream.Write("CLI:PIN:CHECK:false"); // Send a failure message back to the client
                }

            }

            // Update the PIN
            else if ( message.startsWith("UPDATE:") ){
                message.remove(0,7); // Removes the "UPDATE:" part of the message

                char newPin[4] = { message.charAt(0), message.charAt(1), message.charAt(2), message.charAt(3) };
                pinService.UpdatePIN(newPin);
            }
        }

        else if ( message.startsWith("DISARM")){
            Disarm();
        }

        else if ( message.startsWith("ARM")){
            Arm();
        } 
        
    } // < end of the check if there was messages sent to the MCU
    
    // If the system is armed, then respond
    if ( armed == true )
    {
        // If the alarm is currently sounding, check if it has been sounding for 15 minutes and if so then automatically disable the alarm
        if ( alarmState == true ){
            long currentTime = millis() / 1000 / 60; 
            if ( currentTime - alarmStartTime >= 1 ){ //15 ){ // Set to 1 minute for demonstration but should be 15 in practice 
                Disarm();
            }
        }
        else
        {
            // If the sensors and facial recognition has been triggered then sound the alarm
            if ( sensorTriggered == true && facialRecognitionTriggered == true ){
                led.Activate();
                alarmState = true;
                AlarmSequence(); 
            }
            
            // Send a poll request to the facial recognition to check if it has detected anything (only if the system is armed, otherwise there is no point)
            if ( alarmState == false ){
                if ( iters > maxIters){
                    stream.Write("FAC:POLL"); 
                    iters = 0;
                }
                iters++;
            }
        }
    }

    // If the system is not armed yet but the armedStartTime has been set, then wait for the 60 second delay before arming the system
    else if ( armed == false && armedStartTime != -1 ){
        if ( millis() / 1000 - armedStartTime >= 5 ){ // Changed to 5 seconds to preview this. In practice this should be set to 60.
            armed = true;
            armedStartTime = -1;
        }
    }


}

bool MCUController::PollSensors(){
    // Check if the door lock is low (pushed away) and the motion sensor detects motion
    if ( !sensors[0].ReadState() && sensors[1].ReadState() ){ 
        return true;
    }
    else {
        return false;
    }

    // Iterate through the sensors and if one of them is triggered then return true to indicate the alarm should be sounded
    /*for ( Sensor sensor : sensors ){
        if ( sensor.ReadState() ){
            return true;
        }
        // This is to check that ALL of the sensors are activated as per requirements
        //else {
            return false;
        }
    }
    return false;*/
}

void MCUController::AlarmSequence(){
    alarmStartTime = millis() / 1000 / 60; // (gets the start time of the alarm in minutes to wait for a 15 minute timeout before automatic disabling)
    int alarmFrequency = 1000; // Set the alarm frequency to 1000 Hz (can be changed if needed)

    // Turn on the LED and Alarm  
    led.Activate(); //temp?
    alarm.Activate(alarmFrequency); 
    lock.Activate();

    // Send a notification to the client that the alarm has been triggered
    Notification alarmNotification = Notification("Alarm has been triggered!", "ALARM"); 
    alarmNotification.SendNotification(stream); 
}

void MCUController::Arm(){
    alarm.Activate(500); // Higher tone audible feedback from buzzer
    delay(500);
    alarm.Deactivate();

    // Don't arm the system yet, wait for 60 seconds to pass
    armedStartTime = millis() / 1000;
}

void MCUController::Disarm(){
    armed = false;
    alarm.Deactivate();
    lock.Deactivate();
    led.Deactivate();

    alarm.Activate(200); // Low tone audible feedback from buzzer
    delay(500);
    alarm.Deactivate();

    armedStartTime = -1;
    alarmStartTime = -1;
    alarmState = false;
}