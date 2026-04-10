#include "..\Actuator\Actuator.h"

class Buzzer: Actuator{

    private:
        int     alarmFrequency; // The frequency the alarm sounds at (in its peak)
    
    public:
        void    Activate(int frequency);    // Activates the buzzer (overriden from Actuator due to introduction of frequency)
        void    AlarmSequence();            // The sequence ran for the alarm sound

};