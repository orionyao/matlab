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
MCUController controller = MCUController(30, 40, 7, 22, 35); // I put the LED on 22 temporarily (last parameter) so will need changing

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

    String motionStatestr = motionState ? "true" : "false";
    String doorLockStatestr = doorLockState ? "true" : "false";
    Serial.println("MYTEST:" + motionStatestr + ' ' + doorLockStatestr);
    
    // Trigger buzzer if door lock is LOW or motion is detected
    if (!doorLockState || !motionState) {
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

void test2(){
    PINService pinService;

    String loadedPIN = pinService.LoadPIN(); // Load the stored PIN hash
    Serial.print("Loaded PIN hash: ");
    Serial.println(loadedPIN);

    bool checkResult = pinService.CheckPIN("1234"); // Should return true for default PIN
    Serial.print("CheckPIN('1234'): ");
    Serial.println(checkResult);

    pinService.UpdatePIN("5678"); // Update the PIN to a new value
    Serial.println("PIN updated to 5678");

    checkResult = pinService.CheckPIN("5678");
    Serial.print("CheckPIN('5678'): ");
    Serial.println(checkResult);
}
void setup(){
    Serial.begin(9600);
    //test2();
}

void loop(){
    controller.Main();
    delay(20);

    //test(); // Jacob use this pls <--
}