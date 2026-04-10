#include <string>
using namespace std;

class SerialStream{

    private:
        string  port;    // The name of the port (e.g. COM3) used for the stream
    
    public:
        SerialStream(string comPort);

        string  Read();                 // Reads the port
        void    Write(string data);     // Writes across the stream to the destination
        bool    CheckConnection();      // Checks if the connection is still valid
        bool    CheckReadyForMessage(); // Checks if there is a message waiting to be read

};