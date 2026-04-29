#include "Sensor.h"

// Constructor for the Sensor class.
// Initializes the sensor with the specified Arduino pin and ID.
// Configures the pin as an input for reading sensor data.
Sensor::Sensor(int pin, String sensorID) {
    arduinoPin = pin;  // Store the Arduino pin number
    id = sensorID;     // Store the sensor's identifier

    pinMode(arduinoPin, INPUT);  // Configure the pin as an input
}

// Reads the current state of the sensor.
// Returns true if the pin reads HIGH, false otherwise.
bool Sensor::ReadState() {
    return digitalRead(arduinoPin) == HIGH;  // Read pin and check if HIGH
}

// Returns the ID of the sensor.
String Sensor::GetID() {
    return id;
}
