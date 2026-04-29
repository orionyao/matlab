#include <Arduino.h>
using namespace std;  

class Actuator{
    protected:
        int     arduinoPin;     // Physical PIN on the MCU
        bool    state;          // Whether the actuator is ON (TRUE) or OFF (FALSE)
        String  id;             // The name of the actuator
    
    public:
        Actuator();                         // Default constructor
        Actuator(int pin, String actuatorID);

        void    Activate();     // Activates the actuator
        void    Deactivate();   // Deactivates the actuator
        bool    GetState();     // Returns TRUE if the actuator is ON, otherwise FALSE
        String  GetID();        // Gets the name of the actuator device
};