#include "Actuator.h"
#include <arduino.h>

// Default constructor for the Actuator class.
// Initializes the actuator with default values.
Actuator::Actuator() {
    arduinoPin = -1;    // Invalid pin
    id = "";            // Empty ID
    state = false;      // Initialize state to false (off)
}

// Constructor for the Actuator class.
// Initializes the actuator with the specified Arduino pin and ID.
// Sets the initial state to false (deactivated) and configures the pin as output.
Actuator::Actuator(int pin, String actuatorID) {            
    arduinoPin = pin;  // Store the Arduino pin number
    id = actuatorID;    // Store the actuator's identifier
    state = false;      // Initialize state to false (off)

    pinMode(arduinoPin, OUTPUT);  // Configure the pin as an output
    digitalWrite(arduinoPin, LOW);  // Set the pin to LOW to deactivate initially
}

// Activates the actuator by setting the pin HIGH and updating the state.
void Actuator::Activate() {
    digitalWrite(arduinoPin, HIGH);  // Set the pin to HIGH to activate
    state = true;  // Update internal state to true
}

// Deactivates the actuator by setting the pin LOW and updating the state.
void Actuator::Deactivate() {
    digitalWrite(arduinoPin, LOW);  // Set the pin to LOW to deactivate
    state = false;  // Update internal state to false
}

// Returns the current state of the actuator (true if activated, false if deactivated).
bool Actuator::GetState() {
    return state;
}

// Returns the ID of the actuator.
String Actuator::GetID() {
    return id;
}