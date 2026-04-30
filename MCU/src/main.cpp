#include <Arduino.h>
#include ".\MCUController.h"

// MCUController controller = MCUController(30, 40, 7, 8, 22); // What is the solenoid pin?

// void setup(){
  //  Serial.begin(9600);
//}

//void loop(){
   // controller.Main();
   // delay(50);
//}





// Left this test for jacob ;)
#include "..\lib\Sensor\Sensor.h"
#include "..\lib\Buzzer\Buzzer.h"
#include "..\lib\Actuator\Actuator.h"

Sensor doorLock(30, "DoorLock");
Sensor motionSensor(40, "MotionSensor");
Buzzer alarm(7, "Alarm");

void test(){
    Serial.begin(9600);
    delay(1000);
    Serial.println("=== Physical Sensor Testing with Buzzer ===");
    Serial.println("Reading from Pin 30 (Door Lock) and Pin 40 (Motion Sensor)");
    Serial.println("Buzzer on Pin 7 - Triggers when Door Lock is LOW");
    Serial.println();
    bool doorLockState = doorLock.ReadState();
    bool motionState = motionSensor.ReadState();
    
    Serial.print("Door Lock (Pin 30): ");
    Serial.print(doorLockState ? "HIGH" : "LOW");
    Serial.print("  |  Motion Sensor (Pin 40): ");
    Serial.println(motionState ? "HIGH" : "LOW");
    
    // Trigger buzzer if door lock is LOW
    if (!doorLockState) {
        Serial.println(">>> BUZZER ACTIVATED - Door Lock is LOW!");
        alarm.Activate(1000);  // Activate at 1000 Hz
    } else {
        alarm.Deactivate();  // Turn off buzzer when door is HIGH
    }
    
    delay(500);
}