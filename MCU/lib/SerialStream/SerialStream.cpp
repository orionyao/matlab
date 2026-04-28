#include <Arduino.h>
#include ".\SerialStream.h"

SerialStream::SerialStream(String comPort){
    port = comPort;     // Set the port used (acting as a name)
    Serial.begin(9600); // Start the serial communication
}

void SerialStream::Write(String data){
    Serial.println( port + ":" + data );
}

bool SerialStream::CheckConnection(){
    return Serial; // Checks if the serial connection is still valid
}

bool SerialStream::CheckReadyForMessage(){
    return Serial.available() > 0; // Checks if there is a message waiting to be read
}

String SerialStream::Read(){
    if( CheckReadyForMessage() ){
        return Serial.readStringUntil('\n'); // Reads the port until a newline character is read
    }
    else{
        return ""; // Return an empty string if there is no message to read
    }
}