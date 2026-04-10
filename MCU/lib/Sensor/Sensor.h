#include <string>
using namespace std;

class Sensor{

    protected:
        int     arduinoPin;     // The physical pin the sensor is stored with
        string  id;             // The name of the sensor
    
    public:
        Sensor(int pin, string sensorID);

        bool    ReadState();    // Gets the current state of the sensor
        string  GetID();        // Returns the name of the sensor

};