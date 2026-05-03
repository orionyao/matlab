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
- Wait for a bridge trigger before running a 5-second event scan.
- Save a 5-second event video when a stranger is continuously detected.

## Folder Structure

```text
Face-Recognition/
  FaceAccessControl.m                  Main MATLAB program
  README.md                            This file
  access_log.csv                       Recognition/access log
  event_videos/                        Runtime folder for recorded stranger events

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

Shared communication files are kept at the repository root, not duplicated in this folder:

```text
../bridge.py
../SerialReceiver.m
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
1. Enroll person and automatically train model
2. Start camera access recognition
```

Direct commands are also supported:

```matlab
FaceAccessControl("enroll", "ZHAO")
FaceAccessControl("recognize")
```

## Enrollment

Choose option `1`.

The program opens a live camera window, captures training images, and then automatically trains the recognition model.

Enrollment saves:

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

## Automatic Training

Training starts automatically after option `1` finishes enrollment. It runs in the background without showing the MATLAB training-progress window. The trained model is saved to:

```text
models/faceAccessNet.mat
```

Training behavior:

- One enrolled resident: AlexNet feature verification.
- Two or more enrolled residents: AlexNet CNN classification.

## Recognition

Choose option `2`.

The live camera window first waits for a bridge trigger:

```text
Waiting for sensor trigger
```

When the MCU/client side sends `FAC:POLL` or `FAC:VIDEOREC`, the module starts a 5-second event scan. During the scan, the video window shows only:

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
cfg.bridgePort = 5002;
cfg.bridgeStreamID = "FAC";
cfg.commDefaultReply = "0";
%% ================== COMMUNICATION AREA END ==================
```

This project uses bridge communication only. MATLAB does not open the Arduino COM port directly.

### Bridge Mode Only

Use the repository-root `bridge.py` and the project MCU/client protocol. The Python bridge owns the Arduino serial port, while MATLAB connects to the bridge through TCP port `5002`.

Protocol:

```text
MCU -> bridge:
FAC:POLL

bridge -> MATLAB:
POLL

MATLAB -> bridge after the 5-second scan:
MCU:POLL:0    resident / safe
MCU:POLL:1    continuous stranger / alarm condition

bridge -> MCU:
POLL:0
POLL:1
```

## Starting the Python Bridge

Open PowerShell:

```text
Win + R
powershell
```

Run:

```powershell
cd "<repository root>"
python bridge.py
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

Choose option `2`.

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
FAC:VIDEOREC
MCU:POLL:<value>
```

Values:

```text
0 = resident / safe
1 = continuous stranger / alarm condition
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
FAC:IMG:REQUESTLOG:<time>
CLI:IMG:REQUESTLOG:<timestamp>:<file link>
```

The current face-recognition module implements the `POLL` / `VIDEOREC` event pathway. The old uploaded-photo new-face flow is intentionally not used; face enrollment is handled through the local camera.

## Event Video Recording

When a bridge trigger is received, the module scans the camera feed for 5 seconds.

If a stranger is continuously detected during that event window, MATLAB sends:

```text
MCU:POLL:1
CLI:NOTIF:WARNING:Stranger detected and video recorded: <file path>
```

The event video is saved under:

```text
event_videos/
```

Files are named like:

```text
stranger_20260503_203012.mp4
```

If MP4 is unavailable in the MATLAB environment, the module falls back to AVI.

## Common Issues

### MATLAB says connection refused

Cause: Python bridge is not running or port `5002` is not listening.

Fix: start the repository-root `bridge.py` before starting recognition.

### Bridge says `[FAC] No client connected`

Cause: MATLAB facial recognition has not connected to port `5002`.

Fix: run:

```matlab
FaceAccessControl
```

and choose option `2`.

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
- Repository-root `bridge.py` uses `COM3`.
- MATLAB is in bridge mode.
- The live recognition result is actually changing between resident and stranger.

### Multiple bridge windows behave strangely

Only run one `bridge.py` process at a time. Duplicate bridge processes can make MATLAB connect to one process while you watch another window.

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

