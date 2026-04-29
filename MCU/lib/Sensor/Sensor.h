#include <Arduino.h>
using namespace std;

class Sensor{

    protected:
        int     arduinoPin;     // The physical pin the sensor is stored with
        String  id;             // The name of the sensor
    
    public:
        Sensor();                           // Default constructor
        Sensor(int pin, String sensorID);

        bool    ReadState();    // Gets the current state of the sensor
        String  GetID();        // Returns the name of the sensor

};