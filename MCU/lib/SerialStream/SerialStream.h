#include <Arduino.h>
using namespace std;

class SerialStream{

    private:
        String  port;    // The name of the port (e.g. COM3) used for the stream
    
    public:
        SerialStream(String comPort);

        String  Read();                 // Reads the port
        void    Write(String data);     // Writes across the stream to the destination
        bool    CheckConnection();      // Checks if the connection is still valid
        bool    CheckReadyForMessage(); // Checks if there is a message waiting to be read

};