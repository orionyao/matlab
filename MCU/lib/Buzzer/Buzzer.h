#include "../Actuator/Actuator.h"
#include <Arduino.h>

using namespace std;

class Buzzer: public Actuator{

    private:
        int     alarmFrequency; // The frequency the alarm sounds at (in its peak)
    
    public:
        Buzzer();                           // Default constructor
        Buzzer(int pin, String actuatorID);

        void    Activate(int frequency);    // Activates the buzzer (overriden from Actuator due to introduction of frequency)
        void    AlarmSequence();            // The sequence ran for the alarm sound

};