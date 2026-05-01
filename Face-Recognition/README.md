# Face Recognition Access Control

This folder contains the MATLAB facial-recognition module for the ELE226 burglar alarm project. It supports face enrollment, CNN/AlexNet training, live camera recognition, and communication with the MCU through the project Python bridge.

## Main Features

- Enroll residents with a webcam.
- Automatically save raw camera frames and cropped face images.
- Train an AlexNet-based recognition model.
- Support one-person verification and multi-person classification.
- Detect unknown faces as `stranger`.
- Display a simplified live camera overlay:
  - resident: saved person name, for example `ZHAO`
  - unknown: `stranger`
- Communicate recognition results to the MCU:
  - resident / safe: `0`
  - stranger / alarm condition: `1`

## Folder Structure

```text
Face-Recognition/
  FaceAccessControl.m                  Main MATLAB program
  SerialReceiver.m                     MATLAB TCP client used by the Python bridge
  python_bridge.py                     Python bridge between MCU serial and MATLAB
  README.md                            This file
  access_log.csv                       Recognition/access log

  arduino_original_bridge_test/
    arduino_original_bridge_test.ino   Arduino test sketch for the original bridge

  models/
    faceAccessNet.mat                  Trained face-recognition model
    people.csv                         Label-to-name mapping, for example p001 -> ZHAO

  photos/
    p001/, p002/                       Raw enrollment frames

  croppedfaces/
    p001/, p002/                       Cropped training face images
```

## MATLAB Requirements

Install these MATLAB toolboxes/support packages:

- MATLAB
- Deep Learning Toolbox
- Deep Learning Toolbox Model for AlexNet Network
- Computer Vision Toolbox
- Image Processing Toolbox
- MATLAB Support Package for USB Webcams

Useful checks in MATLAB:

```matlab
ver
webcamlist
serialportlist("available")
alexnet
```

If `alexnet` reports that pretrained weights are missing, install:

```text
Deep Learning Toolbox Model for AlexNet Network
```

from MATLAB Add-Ons.

## Python Requirements

Python is required only for bridge communication with the MCU.

Use the official Python installation:

```text
C:\Users\31517\AppData\Local\Programs\Python\Python313\python.exe
```

Install `pyserial`:

```powershell
& "C:\Users\31517\AppData\Local\Programs\Python\Python313\python.exe" -m pip install pyserial
```

Check installation:

```powershell
& "C:\Users\31517\AppData\Local\Programs\Python\Python313\python.exe" -c "import serial; print(serial.VERSION)"
```

Expected output:

```text
3.5
```

## Quick Start in MATLAB

Open MATLAB in this folder:

```matlab
cd "C:\Users\31517\Downloads\CNN method"
FaceAccessControl
```

Menu options:

```text
1. Enroll person and capture training images
2. Train or update recognition model
3. Start camera access recognition
4. Enroll + train + start recognition
```

Direct commands are also supported:

```matlab
FaceAccessControl("enroll", "ZHAO")
FaceAccessControl("train")
FaceAccessControl("recognize")
FaceAccessControl("auto", "ZHAO")
```

## Enrollment

Choose option `1`.

The program opens a live camera window and saves:

```text
photos/<label>/
croppedfaces/<label>/
```

The label-to-name mapping is stored in:

```text
models/people.csv
```

Example:

```text
Label,Name
p001,ZHAO
p002,JACK
```

## Training

Choose option `2`.

Training runs in the background without showing the MATLAB training-progress window. The trained model is saved to:

```text
models/faceAccessNet.mat
```

Training behavior:

- One enrolled resident: AlexNet feature verification.
- Two or more enrolled residents: AlexNet CNN classification.

## Recognition

Choose option `3`.

The live camera window shows only:

```text
ZHAO
JACK
stranger
```

The recognition thresholds are configured in `FaceAccessControl.m`:

```matlab
cfg.confidenceThreshold = 0.95;
cfg.marginThreshold = 0.25;
cfg.singlePersonThreshold = 0.90;
```

Meaning:

- `confidenceThreshold`: minimum classification confidence for multi-person mode.
- `marginThreshold`: required gap between the best and second-best prediction.
- `singlePersonThreshold`: similarity threshold for one-person mode.

Higher values reject more unknown people but may reject residents more often.

## MCU Communication

Communication settings are in the marked area of `FaceAccessControl.m`:

```matlab
%% ================= COMMUNICATION AREA START =================
cfg.commEnabled = true;
cfg.commMode = "bridge";
cfg.bridgePort = 5002;
cfg.bridgeStreamID = "FAC";
cfg.commPort = "COM3";
cfg.commBaudRate = 115200;
cfg.commDefaultReply = "0";
%% ================== COMMUNICATION AREA END ==================
```

Two modes are supported.

### Bridge Mode

Use this with `python_bridge.py` and the project MCU/client protocol:

```matlab
cfg.commMode = "bridge";
```

Protocol:

```text
MCU -> bridge:
FAC:POLL

bridge -> MATLAB:
POLL

MATLAB -> bridge:
MCU:POLL:0    resident / safe
MCU:POLL:1    stranger / alarm condition

bridge -> MCU:
POLL:0
POLL:1
```

### Direct Serial Mode

Use this only when MATLAB directly connects to Arduino/MCU without the Python bridge:

```matlab
cfg.commMode = "serial";
cfg.commPort = "COM3";
```

In this mode MATLAB sends:

```text
POLL:0
POLL:1
```

directly to the MCU.

## Starting the Python Bridge

Open PowerShell:

```text
Win + R
powershell
```

Run:

```powershell
cd "C:\Users\31517\Downloads\CNN method"
& "C:\Users\31517\AppData\Local\Programs\Python\Python313\python.exe" "C:\Users\31517\Downloads\CNN method\python_bridge.py"
```

Expected output:

```text
Attempting to connect to the MCU...
Successfully connected to the MCU.
Attempting connection to client...
```

The original bridge waits for the client connection first, then waits for facial recognition.

If no client app is running, connect a temporary MATLAB client:

```matlab
ClientPort = SerialReceiver(5001, "CLI");
```

Then start recognition:

```matlab
FaceAccessControl
```

Choose option `3`.

The bridge should then show:

```text
Successfully connected to the facial recognition.
Begun listening...
```

## Arduino Bridge Test

Use:

```text
arduino_original_bridge_test/arduino_original_bridge_test.ino
```

This sketch uses:

```cpp
Serial.begin(9600);
```

because the original Python bridge uses:

```python
serial.Serial(SERIAL_PORT, 9600, timeout=None)
```

Arduino behavior:

```text
send FAC:POLL every second
receive POLL:0 -> board L LED off
receive POLL:1 -> board L LED on
```

The Arduino Serial Monitor must be closed while using the bridge, because the Python bridge owns the COM port.

## Message Reference

Main facial-recognition polling:

```text
FAC:POLL
MCU:POLL:<value>
```

Values:

```text
0 = resident / safe
1 = stranger / alarm condition
```

Other project messages from the implementation rough:

```text
MCU:PIN:CHECK:<pin>
CLI:PIN:CHECK:<TRUE/FALSE>
MCU:PIN:UPDATE:<pin>
MCU:DISARM
MCU:ARM
CLI:NOTIF:ALARM:<message>
CLI:NOTIF:WARNING:<message>
CLI:NOTIF:INFO:<message>
FAC:IMG:NEWFACE:<file link>
FAC:IMG:REQUESTLOG:<time>
CLI:IMG:REQUESTLOG:<timestamp>:<file link>
```

The current face-recognition module implements the `POLL` pathway. The other message types are handled by the client/MCU side or can be added later.

## Common Issues

### MATLAB says connection refused

Cause: Python bridge is not running or port `5002` is not listening.

Fix: start `python_bridge.py` before starting recognition.

### Bridge says `[FAC] No client connected`

Cause: MATLAB facial recognition has not connected to port `5002`.

Fix: run:

```matlab
FaceAccessControl
```

and choose option `3`.

### Bridge stops at `Attempting connection to client...`

Cause: the original bridge waits for a client connection on port `5001` before accepting facial recognition.

Fix: start the client app or run:

```matlab
ClientPort = SerialReceiver(5001, "CLI");
```

### Arduino IDE shows no serial output

This is normal in bridge mode. The Arduino Serial Monitor must be closed. Watch the Python bridge PowerShell window instead.

### L LED is always on or always off

Check:

- Arduino sketch uses `Serial.begin(9600)`.
- Python bridge uses `COM3`.
- MATLAB is in bridge mode.
- The live recognition result is actually changing between resident and stranger.

### Multiple bridge windows behave strangely

Only run one `python_bridge.py` process at a time. Duplicate bridge processes can make MATLAB connect to one process while you watch another window.

## GitHub / Git LFS Note

The trained model is large:

```text
models/faceAccessNet.mat
```

It should be stored with Git LFS. After cloning the GitHub repository, run:

```powershell
git lfs pull
```

if the `.mat` model file is not downloaded automatically.

## Privacy Note

The `photos/` and `croppedfaces/` folders contain face images. Do not publish or redistribute them unless all participants agree.
