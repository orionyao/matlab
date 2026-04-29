#include "Buzzer.h"
#include "actuator.h"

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

// Note: This method appears to be incorrectly named as Actuator::Deactivate().
// It should likely be Buzzer::Deactivate() to override the base class method.
// For a buzzer, deactivation should stop the tone using noTone() instead of digitalWrite().
void Actuator::Deactivate() {
    digitalWrite(arduinoPin, LOW);  // This sets the pin LOW, but for buzzer, noTone() is better
    state = false;  // Update internal state to false
}