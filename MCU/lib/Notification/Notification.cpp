#include "Notification.h"

Notification::Notification(String content, String messageType){
    message = content;
    type = messageType;
}

// A function to convert the notification into a format to be sent over the stream.
String Notification::Serialise(){
    return "CLI:NOTIF:" + type + ":" + message; // Serialise the notification in the format "CLI:NOTIF:type:message"
}

// A function to send the notification across the stream. It first serialises the message and then sends it across the stream.
void Notification::SendNotification(SerialStream stream){
    String serialisedMessage = Serialise();
    stream.Write(serialisedMessage);
}