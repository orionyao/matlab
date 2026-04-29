#include ".\MCUController.h"

MCUController::MCUController(int pin_doorLock, int pin_motionSensor, int pin_buzzer, int pin_solenoid)
    : app("CLI"), facialRecongition("FAC"), lock(pin_solenoid, "Solenoid"), alarm(pin_buzzer, "Alarm")
{
    /*  Initialise all values */

    // Sensors
    Sensor doorLock     = Sensor(pin_doorLock, "DoorLock");
    Sensor motionSensor = Sensor(pin_motionSensor, "MotionSensor");
    sensors[0]          = doorLock;
    sensors[1]          = motionSensor;

    // Actuators
    // lock and alarm initialized in member initializer list
    
    // PIN Service is initialised by default.
};

void MCUController::Main(){
    app.Write("MCU:Hello!");
}