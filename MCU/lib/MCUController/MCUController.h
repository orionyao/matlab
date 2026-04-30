#pragma once
#include <Arduino.h>
#include "..\Actuator\Actuator.h"
#include "..\Buzzer\Buzzer.h"
#include "..\Notification\Notification.h"
#include "..\PINService\PINService.h"
#include "..\Sensor\Sensor.h"
#include "..\SerialStream\SerialStream.h"


class MCUController{

    private:
        PINService  pinService;             // Stores/accesses the PIN
        SerialStream stream;
        Sensor      sensors[2];             // The sensors used
        Buzzer      alarm;                  // The alarm
        Actuator    lock;                   // The lock    
        Actuator    led;                    // The LED for the alarm (not sure if we need this?)
        bool        alarmState;             // Whether the alarm is currently sounding or not (TRUE if it is sounding, FALSE if it is not) //NEW

        bool    PollSensors();              // Polls all sensors and checks if criteria meets condition for sending alarm
        //bool    PollFacialRecognition();    // Polls facial recognition if it has detected anything
        //String  CheckAppMessages();         // Checks if the app has sent any messages e.g. the PIN
        void    AlarmSequence();            // Initiates the alarm sequence 
    
    public:
        MCUController(int pin_doorLock, int pin_motionSensor, int pin_buzzer, int pin_solenoid, int pin_led);  

        void    Main();     // Checks all sensors and if facial recognition has detected something. 
                            // if the sensor state has changed then it sends a notification.
                            // if it meets criteria, it will sound the alarm and send alerts to the client.
        

};