#include <Arduino.h>
#include ".\MCUController.h"
#include "..\lib\Sensor\Sensor.h"
#include "..\lib\Buzzer\Buzzer.h"
#include "..\lib\Actuator\Actuator.h"

MCUController controller = MCUController(30, 40, 7, 22, 22); // I put the LED on 22 temporarily (last parameter) so will need changing

void setup(){
    Serial.begin(9600);
}

void loop(){
    controller.Main();
    delay(100);

    //test(); // Jacob use this pls <--
}

// Left this test for jacob ;)
Sensor doorLock(30, "DoorLock");
Sensor motionSensor(40, "MotionSensor");
Buzzer alarm(7, "Alarm");
Actuator solenoid(22, "Solenoid");

void setup(){
    Serial.begin(9600);
    delay(2000); // Wait for 2 seconds before starting the test
    Serial.println("=== Burglar Alarm System Test ===");
}

void loop(){
    bool doorLockState = doorLock.ReadState();
    bool motionState = motionSensor.ReadState();
    
    Serial.print("Door Lock (Pin 30): ");
    Serial.print(doorLockState ? "HIGH" : "LOW");
    Serial.print("  |  Motion Sensor (Pin 40): ");
    Serial.println(motionState ? "HIGH" : "LOW");
    
    // Trigger buzzer if door lock is LOW or motion is detected
    if (!doorLockState || motionState) {
        Serial.println(">>> ALARM ACTIVATED - Door Lock is LOW or Motion Detected!");
        alarm.Activate(1000);
        solenoid.Activate();
    } else {
        alarm.Deactivate();
        solenoid.Deactivate();
    }
    delay(500);
}