#pragma once
#include <Arduino.h>
#include "..\SerialStream\SerialStream.h"

class Notification{

    private:
        String  message;        // The notification message contents
        //int     colour[3];    // The colour of the message border in RGB format (?)
        String  type;           // The type of notification (e.g., "INFO", "WARNING", "ERROR")

        String  Serialise();    // Converts the notification into a format to be sent over the stream
    
    public:
        Notification(String content, String messageType);

        void    SendNotification(SerialStream stream);  // Sends a notification across the stream (calls Serialise)

};