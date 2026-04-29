#include ".\MCUController.h"

MCUController::MCUController(int pin_doorLock, int pin_motionSensor, int pin_buzzer, int pin_solenoid){
    /*  Initialise all values */

    // Sensors
    Sensor doorLock     = Sensor(pin_doorLock, "DoorLock");
    Sensor motionSensor = Sensor(pin_motionSensor, "MotionSensor");
    sensors[0]          = doorLock;
    sensors[1]          = motionSensor;

    // Actuators
    lock    = Actuator(pin_solenoid, "Solenoid");
    alarm   = Buzzer(pin_buzzer, "Alarm"); 
    
    // PIN Service is initialised by default.

    // Stream connections
    app = SerialStream("CLI");
    facialRecongition = SerialStream("FAC");
};