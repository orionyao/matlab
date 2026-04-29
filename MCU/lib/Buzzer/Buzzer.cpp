#include "Buzzer.h"
#include "actuator.h"

// Default constructor for the Buzzer class.
// Initializes the buzzer with default values.
Buzzer::Buzzer() 
    : Actuator(), alarmFrequency(1000) {
}

// Constructor for the Buzzer class.
// Inherits from Actuator and initializes with the specified pin and ID.
// Sets a default alarm frequency of 1000 Hz.
Buzzer::Buzzer(int pin, String id)
    : Actuator(pin, id) {
    alarmFrequency = 1000;  // Default frequency for the buzzer alarm
}

// Activates the buzzer by setting the alarm frequency and playing a tone.
// Overrides the base Activate method to include frequency control.
void Buzzer::Activate(int frequency) {
    alarmFrequency = frequency;  // Update the alarm frequency
    tone(arduinoPin, alarmFrequency);  // Play the tone on the buzzer pin
    state = true;  // Update internal state to true
}


// deactivation function for the buzzer, setting the pin LOW
void Actuator::Deactivate() {
    digitalWrite(arduinoPin, LOW);  // This sets the pin LOW
    state = false;  // Update internal state to false
}