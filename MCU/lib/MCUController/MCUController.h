#include <Arduino.h>
using namespace std;

#include "..\Actuator\Actuator.h"
#include "..\Buzzer\Buzzer.h"
#include "..\Notification\Notification.h"
#include "..\PINService\PINService.h"
#include "..\Sensor\Sensor.h"
#include "..\SerialStream\SerialStream.h"

using namespace std;

class MCUController{

    private:
        PINService  pinService;             // Stores/accesses the PIN
        int         pinAttemptsRemaining;   // How many attempts are left before a cooldown
        int         pinAttemptsMax;         // The maximum attempts before a cooldown
        bool        locked;                 // Whether the system is currently locked
        int         lockoutTime;            // How long the system is locked out for
        int         lockoutRemaining;       // How long the system has left that it is locked out for
        // ^ NOTE: This was not in the UML diagram
        SerialStream app;                   // The stream connected to the client app
        SerialStream facialRecongition;     // The stream connected to the facial recognition
        Sensor      sensors[2];             // The sensors used
        Buzzer      alarm;                  // The alarm
        Actuator    lock;                   // The lock    

        bool    PollSensors();              // Polls all sensors and checks if criteria meets condition for sending alarm
        bool    PollFacialRecognition();    // Polls facial recognition if it has detected anything
        String  CheckAppMessages();         // Checks if the app has sent any messages e.g. the PIN
        void    AlarmSequence();            // Initiates the alarm sequence 
    
    public:
        MCUController(int pin_doorLock, int pin_motionSensor, int pin_buzzer, int pin_solenoid);  

        void    Main();     // Checks all sensors and if facial recognition has detected something. 
                            // if the sensor state has changed then it sends a notification.
                            // if it meets criteria, it will sound the alarm and send alerts to the client.
        

};