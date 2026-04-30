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
        bool        alarmState;             // Whether the alarm is currently sounding or not (TRUE if it is sounding, FALSE if it is not) (NEW)
        bool        armed;                  // Whether the system is armed or not (NEW)
        long        alarmStartTime;         // The time when the alarm was triggered to determine when to automatically disable the alarm (NEW) (in minutes)
        long        armedStartTime;         // The time when the system was armed to provide a 60 second delay before the system is fully armed (NEW) (in seconds)

        bool        PollSensors();          // Polls all sensors and checks if criteria meets condition for sending alarm
        //bool    PollFacialRecognition();    // Polls facial recognition if it has detected anything
        //String  CheckAppMessages();         // Checks if the app has sent any messages e.g. the PIN
        void        AlarmSequence();        // Initiates the alarm sequence 
        void        Arm();                  // Arms the system (turns on the sensors) (NEW)
        void        Disarm();               // Disarms the system (turns off the sensors and alarm) (NEW)
    
    public:
        MCUController(int pin_doorLock, int pin_motionSensor, int pin_buzzer, int pin_solenoid, int pin_led);  

        void    Main();     // Checks all sensors and if facial recognition has detected something. 
                            // if the sensor state has changed then it sends a notification.
                            // if it meets criteria, it will sound the alarm and send alerts to the client.
        

};