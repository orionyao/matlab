# Face Recognition

MATLAB facial-recognition module for the ELE226 Burglar Alarm System.

This module enrolls residents, trains an AlexNet-based recognition model, waits for bridge-triggered sensor events, performs a 5-second recognition scan, records stranger incidents, and reports the result back through the shared bridge protocol.

## Responsibilities

- Capture resident training images from a webcam.
- Crop and store detected faces for model training.
- Train either a single-person verifier or multi-person classifier.
- Delete a resident's stored face data and retrain the model.
- Wait for MCU/client triggers instead of continuously alarming.
- Run a 5-second event scan after `FAC:POLL` or `FAC:VIDEOREC`.
- Return `0` for resident/safe and `1` for continuous stranger.
- Save stranger event videos under `event_videos/`.

## Files

```text
Face-Recognition/
  FaceAccessControl.m        Main MATLAB face-recognition program
  EnrollFace.m               Boot script for resident enrollment
  DeleteFace.m               Boot script for resident deletion
  StartFaceRecognition.m     Boot script for bridge-triggered recognition
  README.md                  Module documentation
  access_log.csv             Runtime recognition log
  event_videos/              Runtime stranger video recordings
  models/                    Trained model and people mapping
  photos/                    Raw enrollment frames
  croppedfaces/              Cropped training faces
  arduino_original_bridge_test/
```

Shared communication files are stored at the repository root and are not duplicated here:

```text
../bridge.py
../SerialReceiver.m
```

## Requirements

MATLAB:

- Deep Learning Toolbox
- Deep Learning Toolbox Model for AlexNet Network
- Computer Vision Toolbox
- Image Processing Toolbox
- MATLAB Support Package for USB Webcams

Python bridge:

- Python
- `pyserial`

Install/check `pyserial`:

```powershell
python -m pip install pyserial
python -c "import serial; print(serial.VERSION)"
```

## Running

Start the repository bridge first:

```powershell
cd "<repository root>"
python bridge.py
```

The original bridge waits for the client connection before accepting facial recognition. If the client is not running, create a temporary client connection in MATLAB:

```matlab
ClientPort = SerialReceiver(5001, "CLI");
```

Then start the face-recognition module from this folder:

```matlab
FaceAccessControl
```

For full-system startup, run the boot script instead. It skips the menu,
opens camera recognition, connects to the bridge, and waits for triggers:

```matlab
StartFaceRecognition
```

Menu:

```text
1. Enroll person and automatically train model
2. Start camera access recognition
```

Direct commands:

```matlab
FaceAccessControl("enroll", "ZHAO")
FaceAccessControl("delete", "ZHAO")
FaceAccessControl("recognize")
```

Shortcut entry points are also provided for integration:

```matlab
EnrollFace("ZHAO")
DeleteFace("ZHAO")
StartFaceRecognition
```

## Enrollment, Deletion, and Training

Option `1` opens the webcam, captures face images, stores the data, then trains the model automatically.

Training data:

```text
photos/<label>/
croppedfaces/<label>/
```

People mapping:

```text
models/people.csv
```

Trained model:

```text
models/faceAccessNet.mat
```

Training modes:

- One resident: AlexNet feature verifier.
- Two or more residents: AlexNet transfer-learning classifier.

To delete a resident without using the menu:

```matlab
FaceAccessControl("delete", "ZHAO")
```

This removes the matching entry from `models/people.csv`, deletes that resident's folders under `photos/` and `croppedfaces/`, then retrains the model from the remaining residents. If no residents remain, the old trained model is removed.

## Recognition Flow

Option `2` opens the camera and waits for a bridge trigger.

Idle display:

```text
Waiting for sensor trigger
```

Trigger messages:

```text
FAC:POLL
FAC:VIDEOREC
```

After the bridge forwards the message, MATLAB receives:

```text
POLL
VIDEOREC
```

The module then scans for 5 seconds. After that single event window, it replies once and returns to idle until the next trigger.

## Bridge Protocol

Result sent by MATLAB:

```text
MCU:POLL:0    resident / safe
MCU:POLL:1    continuous stranger / alarm condition
```

The bridge forwards this to the MCU as:

```text
POLL:0
POLL:1
```

When a stranger event is confirmed, MATLAB also notifies the client:

```text
CLI:NOTIF:WARNING:Stranger detected and video recorded: <file path>
```

## Event Recording

When a stranger is continuously detected during the 5-second event scan, the annotated video is saved to:

```text
event_videos/
```

Example:

```text
event_videos/stranger_20260503_203012.mp4
```

If MP4 writing is unavailable, the module falls back to AVI.

## Thresholds

Main thresholds are configured in `FaceAccessControl.m`:

```matlab
cfg.confidenceThreshold = 0.98;
cfg.marginThreshold = 0.25;
cfg.singlePersonThreshold = 0.90;
cfg.eventMonitorSeconds = 5;
```

Higher recognition thresholds reject strangers more strongly but can also reject residents under poor lighting or unusual angles.

## Testing With an Empty Arduino

An empty Arduino can mimic the MCU by:

- sending `FAC:POLL` every few seconds;
- receiving `POLL:0` / `POLL:1`;
- using the board LED as the alarm indicator.

Run Chain:

```text
Arduino -> FAC:POLL
bridge -> POLL
MATLAB -> 5-second scan
MATLAB -> MCU:POLL:0/1
bridge -> POLL:0/1
Arduino LED updates
```


