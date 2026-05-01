# SimpleFaceRecognition
Face recognition from training pretrained neural network alexnet and using cascade object detector for cropping faces.
Using capturefacesfromvideo.m to get training data from video and saving images of faces.
And using cropface.m to crop faces from images from training data.
And training Convolutional Neural Network alexnet by modifying output layesrs by number of subjects and using rmsprop optimizer.
Using trained newnet for face recognition.

## Face access control program

`FaceAccessControl.m` integrates the original camera capture, face cropping, CNN training, and live recognition flow into a simple access-control program.
During enrollment, it opens a real-time camera window, draws the detected/tracked face box and feature points, and automatically saves training images.

Run these commands in MATLAB from this project folder:

```matlab
FaceAccessControl
```

or use a direct action:

```matlab
FaceAccessControl enroll "Alice"   % capture and store face images for training
FaceAccessControl train            % train/update the CNN model
FaceAccessControl recognize        % start live camera access recognition
FaceAccessControl auto "Alice"     % enroll, train, then start recognition
```

The program stores raw camera frames in `photos/<person-label>/`, cropped face training images in `croppedfaces/<person-label>/`, the trained model in `models/faceAccessNet.mat`, and access records in `access_log.csv`.

Requirements: MATLAB with Deep Learning Toolbox, Computer Vision Toolbox, Image Acquisition Support Package for OS Generic Video Interface, and the AlexNet support package.

