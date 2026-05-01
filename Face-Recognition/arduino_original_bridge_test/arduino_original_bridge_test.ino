const int ledPin = 13;
unsigned long lastPoll = 0;

void setup() {
  pinMode(ledPin, OUTPUT);

  // Original Python bridge uses 9600:
  // serial.Serial(SERIAL_PORT, 9600, timeout=None)
  Serial.begin(9600);
}

void loop() {
  if (millis() - lastPoll >= 1000) {
    // Original bridge reads the first 3 chars as ID and forwards data[4:].
    // This becomes "POLL" on the MATLAB facial-recognition side.
    Serial.println("FAC:POLL");
    lastPoll = millis();
  }

  if (Serial.available()) {
    String msg = Serial.readStringUntil('\n');
    msg.trim();

    // MATLAB sends "MCU:POLL:0/1" to the bridge.
    // Original bridge strips "MCU:" and Arduino receives "POLL:0/1".
    if (msg == "POLL:0") {
      digitalWrite(ledPin, LOW);
      Serial.println("CLI:ACK:RESIDENT");
    }
    else if (msg == "POLL:1") {
      digitalWrite(ledPin, HIGH);
      Serial.println("CLI:ACK:STRANGER");
    }
  }
}
