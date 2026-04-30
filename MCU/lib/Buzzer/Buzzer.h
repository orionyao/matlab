#pragma once
#include "../Actuator/Actuator.h"
#include <Arduino.h>

class Buzzer: public Actuator{

    private:
        int     alarmFrequency; // The frequency the alarm sounds at (in its peak)
    
    public:
        Buzzer(int pin, String actuatorID);
        void    Deactivate();               // Deactivates the buzzer (overriden from Actuator to stop the tone instead of setting pin LOW)
        void    Activate(int frequency);    // Activates the buzzer (overriden from Actuator due to introduction of frequency)
        void    AlarmSequence();            // The sequence ran for the alarm sound

};