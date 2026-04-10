#include <string>
#include "..\SerialStream\SerialStream.h"
using namespace std;

class Notification{

    private:
        string  message;        // The notification message contents
        int     colour[3];      // The colour of the message border in RGB format (?)

        string  Serialise();    // Converts the notification into a format to be sent over the stream
    
    public:
        Notification(string content, int colour[3]);

        void    SendNotification(SerialStream stream);  // Sends a notification across the stream (calls Serialise)

};