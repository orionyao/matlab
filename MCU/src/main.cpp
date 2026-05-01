#include <Arduino.h>
#include ".\MCUController.h"
#include "..\lib\Sensor\Sensor.h"
#include "..\lib\Buzzer\Buzzer.h"
#include "..\lib\Actuator\Actuator.h"
Sensor doorLock = Sensor(30, "DoorLock");
Sensor motionSensor = Sensor(40, "MotionSensor");
Buzzer alarm = Buzzer(7, "Alarm");
Actuator solenoid = Actuator(22, "Solenoid");
Actuator led = Actuator(35, "LED");

void test(){
    

    Serial.begin(9600);
   
    
    //delay(200); // Wait for 2 seconds before starting the test
    Serial.println("=== Burglar Alarm System Test ===");


    bool doorLockState = doorLock.ReadState();
    bool motionState = motionSensor.ReadState();
    
    Serial.print("Door Lock (Pin 30): ");
    Serial.print(doorLockState);
    Serial.print("  |  Motion Sensor (Pin 40): ");
    Serial.println(motionState);
    
    // Trigger buzzer if door lock is LOW or motion is detected
    if (!doorLockState || motionState) {
        Serial.println(">>> ALARM ACTIVATED - Door Lock is LOW or Motion Detected!");
        alarm.Activate(1000);
        solenoid.Activate();
        led.Activate();
    } else {
        alarm.Deactivate();
        solenoid.Deactivate();
        led.Deactivate();
    }
    delay(100);
}

MCUController controller = MCUController(30, 40, 7, 22, 35); // I put the LED on 22 temporarily (last parameter) so will need changing

void setup(){
    Serial.begin(9600);

}

void loop(){
    controller.Main();
    delay(100);

    //test(); // Jacob use this pls <--
}

// Left this test for jacob ;)

