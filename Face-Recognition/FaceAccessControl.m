
function FaceAccessControl(action, personName)
% FACEACCESSCONTROL Camera-based facial recognition for the alarm system.
% This module enrolls residents, trains the access model, then waits for
% bridge-triggered recognition events from the MCU/client side.

% FaceAccessControl                 % show menu
% FaceAccessControl enroll "Alice"  % capture training images, then train
% FaceAccessControl delete "Alice"  % delete a resident and retrain
% FaceAccessControl recognize       % start access-control recognition

ensureSharedProjectPath();
cfg = accessConfig();
ensureProjectFolders(cfg);

if nargin < 1 || strlength(string(action)) == 0
    action = chooseAction();
end

action = lower(string(action));
if nargin < 2
    personName = "";
end

switch action
    case "enroll"
        if strlength(string(personName)) == 0
            personName = input('Enter person name to enroll: ', 's');
        end
        enrollPerson(cfg, string(personName));
        trainAccessModel(cfg);

    case "recognize"
        runAccessRecognition(cfg);

    case "delete"
        if strlength(string(personName)) == 0
            personName = input('Enter person name to delete: ', 's');
        end
        deletePerson(cfg, string(personName));

    otherwise
        error('Unknown action: %s. Use enroll, delete, or recognize.', action);
end
end

function ensureSharedProjectPath()
faceRoot = faceModuleDir();
candidateRoots = {faceRoot, fileparts(faceRoot)};

for i = 1:numel(candidateRoots)
    projectRoot = candidateRoots{i};
    sharedSerialReceiver = fullfile(projectRoot, 'SerialReceiver.m');
    if exist(sharedSerialReceiver, 'file') && ~contains(path, projectRoot)
        addpath(projectRoot);
        return;
    end
end
end

function cfg = accessConfig()
faceRoot = faceModuleDir();
cfg.photosDir = fullfile(faceRoot, 'photos');
cfg.croppedDir = fullfile(faceRoot, 'croppedfaces');
cfg.modelDir = fullfile(faceRoot, 'models');
cfg.modelFile = fullfile(cfg.modelDir, 'faceAccessNet.mat');
cfg.peopleFile = fullfile(cfg.modelDir, 'people.csv');
cfg.logFile = fullfile(faceRoot, 'access_log.csv');
cfg.eventVideoDir = fullfile(faceRoot, 'event_videos');
cfg.inputSize = [227 227];
cfg.faceMinSize = [60 60];
cfg.faceMergeThreshold = 10;
cfg.bboxPad = 25;
cfg.imageExtensions = {'.jpg', '.jpeg', '.png', '.bmp'};
cfg.captureCount = 80;
cfg.captureEveryNFrames = 3;
cfg.capturePause = 0.15;
cfg.confidenceThreshold = 0.98;   % Higher more strangers are rejected.
cfg.marginThreshold = 0.25;   % Higher ambiguous matches are rejected.
cfg.singlePersonThreshold = 0.90;  % Higher stricter one-person access.
cfg.featureLayer = 'fc7';
cfg.minImagesPerPerson = 1;
cfg.maxEpochs = 5;
cfg.miniBatchSize = 32;
cfg.learningRate = 1e-5;
cfg.showTrainingProgress = false;
cfg.eventMonitorSeconds = 5;
cfg.eventVideoFrameRate = 10;
cfg.eventDecisionTolerance = 0.5;

% 
% Bridge communication

% The bridge strips the leading FAC: prefix before MATLAB receives messages.
% Supported triggers: POLL and VIDEOREC.
cfg.commEnabled = true;
cfg.bridgePort = 5002;
cfg.bridgeStreamID = "FAC";
cfg.commDefaultReply = "0";
end

function faceRoot = faceModuleDir()
faceRoot = fileparts(mfilename('fullpath'));
end

function action = chooseAction()
fprintf('\n=== Face Access Control ===\n');
fprintf('1. Enroll person and automatically train model\n');
fprintf('2. Start camera access recognition\n');
choice = input('Choose action number: ', 's');

switch strtrim(choice)
    case '1'
        action = "enroll";
    case '2'
        action = "recognize";
    otherwise
        error('Invalid choice.');
end
end

function ensureProjectFolders(cfg)
folders = {cfg.photosDir, cfg.croppedDir, cfg.modelDir, cfg.eventVideoDir};
for i = 1:numel(folders)
    if ~exist(folders{i}, 'dir')
        mkdir(folders{i});
    end
end

if ~exist(cfg.peopleFile, 'file')
    people = table(string.empty(0, 1), string.empty(0, 1), ...
        'VariableNames', {'Label', 'Name'});
    writetable(people, cfg.peopleFile);
end
end

function enrollPerson(cfg, personName)
personName = strtrim(personName);
if strlength(personName) == 0
    error('Person name cannot be empty.');
end

[label, displayName] = getOrCreatePersonLabel(cfg, personName);
rawDir = fullfile(cfg.photosDir, label);
cropDir = fullfile(cfg.croppedDir, label);
if ~exist(rawDir, 'dir'), mkdir(rawDir); end
if ~exist(cropDir, 'dir'), mkdir(cropDir); end

faceDetector = vision.CascadeObjectDetector( ...
    'FrontalFaceCART', ...
    'MinSize', cfg.faceMinSize, ...
    'MergeThreshold', cfg.faceMergeThreshold);
cam = webcam();
cleanup = onCleanup(@() cleanupCamera(cam, faceDetector));

previewFrame = snapshot(cam);
display = createVideoDisplay(previewFrame, 'Capture training images - close to stop early');
displayCleanup = onCleanup(@() closeVideoDisplay(display));

fprintf('Capturing training images for %s. Target new images: %d.\n', displayName, cfg.captureCount);
fprintf('Slowly turn your head and vary expression/distance for better recognition.\n');

saved = countImages(cropDir);
target = saved + cfg.captureCount;
frameIdx = 0;

while isVideoDisplayOpen(display) && ~escapePressed(display) && saved < target
    frameIdx = frameIdx + 1;
    frame = snapshot(cam);
    frameGray = frameToGray(frame);
    detectFrame = histeq(frameGray);

    bboxes = step(faceDetector, detectFrame);
    validBoxes = bboxes(all(bboxes(:, 3:4) >= cfg.faceMinSize, 2), :);

    if size(validBoxes, 1) == 1
        faceBox = bboxToImageBounds(addPaddingToBBox(validBoxes(1, :), cfg.bboxPad), size(frame));
        annotated = insertShape(frame, 'Rectangle', validBoxes(1, :), ...
            'LineWidth', 4, 'Color', 'cyan');
        annotated = insertText(annotated, [10 10], ...
            sprintf('%s %d/%d CAPTURE', char(displayName), saved, target), ...
            'FontSize', 18, 'BoxColor', 'cyan', 'TextColor', 'black');

        if mod(frameIdx, cfg.captureEveryNFrames) == 0
            faceImg = cropByBBox(frame, faceBox);
            saved = saved + 1;
            rawPath = fullfile(rawDir, sprintf('%05d.jpg', saved));
            cropPath = fullfile(cropDir, sprintf('%05d.jpg', saved));
            imwrite(frame, rawPath);
            imwrite(faceImg, cropPath);
            annotated = insertText(annotated, [10 45], sprintf('Saved %d/%d', saved, target), ...
                'FontSize', 18, 'BoxColor', 'green', 'TextColor', 'white');
            pause(cfg.capturePause);
        end
    elseif size(validBoxes, 1) > 1
        annotated = insertShape(frame, 'Rectangle', validBoxes, ...
            'LineWidth', 3, 'Color', 'yellow');
        annotated = insertText(annotated, [10 10], 'Multiple faces detected - not saving', ...
            'FontSize', 18, 'BoxColor', 'yellow', 'TextColor', 'black');
    else
        annotated = insertText(frame, [10 10], 'No face detected', ...
            'FontSize', 18, 'BoxColor', 'red', 'TextColor', 'white');
    end

    showVideoFrame(display, annotated);
end

fprintf('Capture complete: %s. Current valid training images: %d.\n', ...
    fullfile('croppedfaces', label), saved);
if saved == 0
    fprintf('No training images were saved. Move closer to the camera or improve lighting, then enroll again.\n');
end
end

function captureTrainingImagesWithCamera(cfg, personName, cam, faceDetector, display)
personName = strtrim(string(personName));
if strlength(personName) == 0
    error('Person name cannot be empty.');
end

[label, displayName] = getOrCreatePersonLabel(cfg, personName);
rawDir = fullfile(cfg.photosDir, label);
cropDir = fullfile(cfg.croppedDir, label);
if ~exist(rawDir, 'dir'), mkdir(rawDir); end
if ~exist(cropDir, 'dir'), mkdir(cropDir); end

fprintf('Capturing training images for %s. Target new images: %d.\n', displayName, cfg.captureCount);
fprintf('Slowly turn your head and vary expression/distance for better recognition.\n');

saved = countImages(cropDir);
target = saved + cfg.captureCount;
frameIdx = 0;

while isVideoDisplayOpen(display) && ~escapePressed(display) && saved < target
    frameIdx = frameIdx + 1;
    frame = snapshot(cam);
    frameGray = frameToGray(frame);
    detectFrame = histeq(frameGray);

    bboxes = step(faceDetector, detectFrame);
    validBoxes = bboxes(all(bboxes(:, 3:4) >= cfg.faceMinSize, 2), :);

    if size(validBoxes, 1) == 1
        faceBox = bboxToImageBounds(addPaddingToBBox(validBoxes(1, :), cfg.bboxPad), size(frame));
        annotated = insertShape(frame, 'Rectangle', validBoxes(1, :), ...
            'LineWidth', 4, 'Color', 'cyan');
        annotated = insertText(annotated, [10 10], ...
            sprintf('%s %d/%d TRAIN', char(displayName), saved, target), ...
            'FontSize', 18, 'BoxColor', 'cyan', 'TextColor', 'black');

        if mod(frameIdx, cfg.captureEveryNFrames) == 0
            faceImg = cropByBBox(frame, faceBox);
            saved = saved + 1;
            rawPath = fullfile(rawDir, sprintf('%05d.jpg', saved));
            cropPath = fullfile(cropDir, sprintf('%05d.jpg', saved));
            imwrite(frame, rawPath);
            imwrite(faceImg, cropPath);
            annotated = insertText(annotated, [10 45], sprintf('Saved %d/%d', saved, target), ...
                'FontSize', 18, 'BoxColor', 'green', 'TextColor', 'white');
            pause(cfg.capturePause);
        end
    elseif size(validBoxes, 1) > 1
        annotated = insertShape(frame, 'Rectangle', validBoxes, ...
            'LineWidth', 3, 'Color', 'yellow');
        annotated = insertText(annotated, [10 10], 'Multiple faces detected - not saving', ...
            'FontSize', 18, 'BoxColor', 'yellow', 'TextColor', 'black');
    else
        annotated = insertText(frame, [10 10], 'No face detected', ...
            'FontSize', 18, 'BoxColor', 'red', 'TextColor', 'white');
    end

    showVideoFrame(display, annotated);
end

fprintf('Capture complete: %s. Current valid training images: %d.\n', ...
    fullfile('croppedfaces', label), saved);
if saved == 0
    fprintf('No training images were saved. Move closer to the camera or improve lighting, then enroll again.\n');
end
end

function deletePerson(cfg, personName)
personName = strtrim(personName);
if strlength(personName) == 0
    error('Person name cannot be empty.');
end

people = readPeopleTable(cfg);
matchIdx = find(strcmpi(people.Name, personName), 1);
if isempty(matchIdx)
    if height(people) > 0
        disp(people(:, {'Label', 'Name'}));
    end
    error('Person "%s" was not found in models/people.csv.', personName);
end

label = string(people.Label(matchIdx));
displayName = string(people.Name(matchIdx));
removePersonImageFolder(cfg.photosDir, label);
removePersonImageFolder(cfg.croppedDir, label);

people(matchIdx, :) = [];
writetable(people, cfg.peopleFile);
fprintf('Deleted face data for %s (%s).\n', displayName, label);

if height(people) == 0
    deleteModelIfPresent(cfg);
    fprintf('No residents remain. Existing recognition model was removed.\n');
else
    fprintf('Retraining access model after deleting %s.\n', displayName);
    trainAccessModel(cfg);
end
end

function trainAccessModel(cfg)
syncCroppedFaces(cfg);

imds = imageDatastore(cfg.croppedDir, ...
    'IncludeSubfolders', true, ...
    'LabelSource', 'foldernames', ...
    'FileExtensions', cfg.imageExtensions);

labels = categories(imds.Labels);
if isempty(imds.Files)
    error('No valid face images were found under croppedfaces. Run FaceAccessControl enroll first.');
end

labelCounts = countEachLabel(imds);
if any(labelCounts.Count < cfg.minImagesPerPerson)
    disp(labelCounts);
    error('Each person needs at least %d valid face image(s). Enroll more images first.', ...
        cfg.minImagesPerPerson);
end

imds.ReadFcn = @(loc) imresize(imread(loc), cfg.inputSize);
people = readPeopleTable(cfg);
trainedAt = datetime('now');

if isscalar(labels)
    trainSinglePersonModel(cfg, imds, labels, people, trainedAt);
    return;
end

if all(labelCounts.Count >= 2)
    [trainSet, testSet] = splitEachLabel(imds, 0.8, 'randomized');
else
    trainSet = imds;
    testSet = [];
    fprintf('Some people have only one image. Training will use all images and skip test accuracy.\n');
end

net = getPretrainedAlexNet();
layers = net.Layers;
layers(23) = fullyConnectedLayer(numel(labels), ...
    'Name', 'access_fc', ...
    'WeightLearnRateFactor', 10, ...
    'BiasLearnRateFactor', 10);
layers(25) = classificationLayer('Name', 'access_output');

opts = trainingOptions('rmsprop', ...
    'InitialLearnRate', cfg.learningRate, ...
    'MaxEpochs', cfg.maxEpochs, ...
    'MiniBatchSize', cfg.miniBatchSize, ...
    'Shuffle', 'every-epoch', ...
    'Plots', trainingPlotMode(cfg), ...
    'Verbose', false);

fprintf('Training access model. People: %d, images: %d.\n', numel(labels), numel(imds.Files));
[newnet, info] = trainNetwork(trainSet, layers, opts);

scores = [];
if isempty(testSet)
    accuracy = NaN;
else
    [predictedLabels, scores] = classify(newnet, testSet);
    accuracy = mean(predictedLabels == testSet.Labels);
    fprintf('Test accuracy: %.2f%%.\n', accuracy * 100);
end

modelType = "cnn-classifier";
save(cfg.modelFile, 'modelType', 'newnet', 'info', 'accuracy', 'labels', 'people', 'scores', 'trainedAt');
fprintf('Model saved: %s\n', cfg.modelFile);
end

function trainSinglePersonModel(cfg, imds, labels, people, trainedAt)
featureNet = getPretrainedAlexNet();
featureLayer = cfg.featureLayer;
features = activations(featureNet, imds, featureLayer, 'OutputAs', 'rows');
features = normalizeFeatureRows(features);
templateFeatures = mean(features, 1);
templateFeatures = normalizeFeatureRows(templateFeatures);

if size(features, 1) >= 2
    trainSimilarity = features * templateFeatures';
    singlePersonThreshold = max(0.55, min(cfg.singlePersonThreshold, mean(trainSimilarity) - 2 * std(trainSimilarity)));
else
    singlePersonThreshold = cfg.singlePersonThreshold;
end

modelType = "single-person-verifier";
info = [];
accuracy = NaN;
scores = [];
save(cfg.modelFile, 'modelType', 'featureNet', 'featureLayer', 'templateFeatures', ...
    'singlePersonThreshold', 'info', 'accuracy', 'labels', 'people', 'scores', 'trainedAt');

fprintf('Single-person access model saved: %s\n', cfg.modelFile);
fprintf('Authorized label: %s, stranger threshold: %.2f.\n', string(labels(1)), singlePersonThreshold);
end

function runAccessRecognition(cfg)
if exist(cfg.modelFile, 'file')
    model = load(cfg.modelFile);
else
    model = [];
    fprintf('Model file was not found. Recognition will wait for FAC:TRAIN:<name> before access decisions are available.\n');
end

faceDetector = vision.CascadeObjectDetector( ...
    'FrontalFaceCART', ...
    'MinSize', cfg.faceMinSize, ...
    'MergeThreshold', cfg.faceMergeThreshold);
cam = webcam();
cleanup = onCleanup(@() cleanupCamera(cam, faceDetector));

previewFrame = snapshot(cam);
display = createVideoDisplay(previewFrame, 'Face access recognition - close to stop');
displayCleanup = onCleanup(@() closeVideoDisplay(display));

% Connect to the repository bridge. Recognition can still run without it,
% but MCU/client triggering will be unavailable.
comm = openMcuCommunication(cfg);

lastLogTime = datetime('now') - seconds(10);
event = createRecognitionEvent();
fprintf('Access recognition started. Confidence threshold: %.2f, margin threshold: %.2f.\n', ...
    cfg.confidenceThreshold, cfg.marginThreshold);
fprintf('Waiting for bridge trigger. Event monitoring window: %.1f seconds.\n', cfg.eventMonitorSeconds);

while isVideoDisplayOpen(display) && ~escapePressed(display)
    frame = snapshot(cam);

    % The camera stays live. Bridge commands can either start one access
    % judgement window or switch into enrollment/training mode.
    commands = readFaceRecognitionCommands(comm);
    for commandIdx = 1:numel(commands)
        command = commands(commandIdx);
        if command.Type == "TRAIN"
            [model, event] = handleTrainingCommand(cfg, cam, faceDetector, display, model, comm, command.Argument);
        elseif command.Type == "EVENT" && ~event.Active
            event = startRecognitionEvent(command.Message);
        end
    end

    [annotated, result] = recognizeAccessFrame(frame, faceDetector, model, cfg, event.Active);

    if event.Active
        event = updateRecognitionEvent(event, annotated, result);
        annotated = addEventOverlay(annotated, event, cfg);

        % Once the 5-second window ends, reply once and reset to idle.
        if isRecognitionEventComplete(event, cfg)
            [replyToMcu, videoPath] = finishRecognitionEvent(cfg, event);
            sendMcuPollResponse(comm, replyToMcu);

            if replyToMcu == "1"
                sendClientNotification(comm, "WARNING", ...
                    "Stranger detected and video recorded: " + videoPath);
            end

            event = createRecognitionEvent();
        end
    end

    showVideoFrame(display, annotated);

    if event.Active && result.HasFace && seconds(datetime('now') - lastLogTime) > 2
        appendAccessLog(cfg, result.Name, result.Label, result.Confidence, result.Action);
        lastLogTime = datetime('now');
    end
end
end

function [model, event] = handleTrainingCommand(cfg, cam, faceDetector, display, model, comm, personName)
event = createRecognitionEvent();
personName = strtrim(string(personName));

if strlength(personName) == 0
    fprintf('Ignored FAC:TRAIN command because no name was provided.\n');
    sendClientNotification(comm, "WARNING", "Face training command ignored because no name was provided.");
    return;
end

fprintf('Face training command received for %s.\n', personName);
sendClientNotification(comm, "INFO", "Face training started for " + personName + ".");

try
    captureTrainingImagesWithCamera(cfg, personName, cam, faceDetector, display);
    trainAccessModel(cfg);
    model = load(cfg.modelFile);
    sendClientNotification(comm, "INFO", "A new face has been added to the system: " + personName + ".");
catch ME
    fprintf('Face training failed for %s: %s\n', personName, ME.message);
    sendClientNotification(comm, "WARNING", "Face training failed for " + personName + ": " + ME.message);
end
end

function event = createRecognitionEvent()
% CREATE RECOGNITION EVENT
% Stores state for one sensor-triggered 5-second recognition window.
event = struct( ...
    'Active', false, ...
    'Trigger', "", ...
    'StartTime', NaT, ...
    'FirstStrangerTime', NaT, ...
    'AllDetectedFacesWereStrangers', true, ...
    'FrameCount', 0, ...
    'StrangerFrameCount', 0, ...
    'Frames', {{}});
end

function event = startRecognitionEvent(triggerMessage)
event = createRecognitionEvent();
event.Active = true;
event.Trigger = string(triggerMessage);
event.StartTime = datetime('now');
fprintf('Face recognition event started by bridge message: %s\n', event.Trigger);
end

function [annotated, result] = recognizeAccessFrame(frame, faceDetector, model, cfg, isEventActive)
% RECOGNIZE ACCESS FRAME
% Returns a simplified resident/stranger result for one camera frame.
result = defaultRecognitionResult();

if ~isEventActive
    annotated = insertText(frame, [10 10], 'Waiting for sensor trigger', ...
        'FontSize', 18, 'BoxColor', 'black', 'TextColor', 'white');
    return;
end

if isempty(model)
    annotated = insertText(frame, [10 10], 'No trained model - waiting for FAC:TRAIN:name', ...
        'FontSize', 18, 'BoxColor', 'red', 'TextColor', 'white');
    result.Action = "NO_MODEL";
    return;
end

[faceImg, bbox, hasFace] = cropLargestFace(frame, faceDetector);
if ~hasFace
    annotated = insertText(frame, [10 10], 'No face detected', ...
        'FontSize', 18, 'BoxColor', 'black', 'TextColor', 'white');
    result.Action = "NO_FACE";
    return;
end

faceImg = imresize(faceImg, cfg.inputSize);
[label, confidence, ~, isKnown] = recognizeFaceImage(model, faceImg, cfg);
name = lookupPersonName(model.people, label);

result.HasFace = true;
result.Label = label;
result.Confidence = confidence;

if isKnown
    result.Name = name;
    result.Action = "OPEN";
    result.IsStranger = false;
    annotated = insertObjectAnnotation(frame, 'rectangle', bbox, char(name), 'Color', 'green');
else
    result.Name = "stranger";
    result.Action = "LOCKED";
    result.IsStranger = true;
    annotated = insertObjectAnnotation(frame, 'rectangle', bbox, 'stranger', 'Color', 'red');
end
end

function result = defaultRecognitionResult()
result = struct( ...
    'HasFace', false, ...
    'Name', "", ...
    'Label', "", ...
    'Confidence', 0, ...
    'Action', "WAIT", ...
    'IsStranger', false);
end

function event = updateRecognitionEvent(event, annotatedFrame, result)
% UPDATE RECOGNITION EVENT
% A valid alarm event requires detected faces to remain stranger throughout
% the event window. Resident or no-face frames break the continuous sequence.
event.FrameCount = event.FrameCount + 1;
event.Frames{end + 1} = annotatedFrame;

if result.HasFace && result.IsStranger
    event.StrangerFrameCount = event.StrangerFrameCount + 1;
    if isnat(event.FirstStrangerTime)
        event.FirstStrangerTime = datetime('now');
    end
elseif result.HasFace || ~isnat(event.FirstStrangerTime)
    event.AllDetectedFacesWereStrangers = false;
end
end

function annotated = addEventOverlay(frame, event, cfg)
elapsed = seconds(datetime('now') - event.StartTime);
remaining = max(0, cfg.eventMonitorSeconds - elapsed);
statusText = sprintf('Event scan %.1fs remaining', remaining);
annotated = insertText(frame, [10 45], statusText, ...
    'FontSize', 18, 'BoxColor', 'blue', 'TextColor', 'white');
end

function tf = isRecognitionEventComplete(event, cfg)
tf = event.Active && seconds(datetime('now') - event.StartTime) >= cfg.eventMonitorSeconds;
end

function [replyToMcu, videoPath] = finishRecognitionEvent(cfg, event)
% FINISH RECOGNITION EVENT
% Reply 1 only when stranger was continuously present for the event window.
videoPath = "";
strangerDuration = 0;
if ~isnat(event.FirstStrangerTime)
    strangerDuration = seconds(datetime('now') - event.FirstStrangerTime);
end

isContinuousStranger = event.AllDetectedFacesWereStrangers && ...
    event.StrangerFrameCount > 0 && ...
    strangerDuration >= cfg.eventMonitorSeconds - cfg.eventDecisionTolerance;

if isContinuousStranger
    replyToMcu = "1";
    videoPath = saveEventVideo(cfg, event);
    fprintf('Event result: stranger confirmed. Video saved: %s\n', videoPath);
else
    replyToMcu = "0";
    fprintf('Event result: no continuous stranger detected.\n');
end
end

function videoPath = saveEventVideo(cfg, event)
% SAVE EVENT VIDEO
% MP4 is preferred for easy playback; AVI is used as a fallback.
if ~exist(cfg.eventVideoDir, 'dir')
    mkdir(cfg.eventVideoDir);
end

timestamp = string(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
mp4Path = fullfile(cfg.eventVideoDir, "stranger_" + timestamp + ".mp4");
aviPath = fullfile(cfg.eventVideoDir, "stranger_" + timestamp + ".avi");

try
    writeEventFrames(mp4Path, 'MPEG-4', cfg.eventVideoFrameRate, event.Frames);
    videoPath = string(mp4Path);
catch ME
    fprintf('MP4 event video failed, falling back to AVI. Error: %s\n', ME.message);
    writeEventFrames(aviPath, 'Motion JPEG AVI', cfg.eventVideoFrameRate, event.Frames);
    videoPath = string(aviPath);
end
end

function writeEventFrames(videoPath, profile, frameRate, frames)
if isempty(frames)
    error('No event frames were captured.');
end

writer = VideoWriter(char(videoPath), profile);
writer.FrameRate = frameRate;
open(writer);
cleanup = onCleanup(@() close(writer));

for i = 1:numel(frames)
    writeVideo(writer, frames{i});
end
end

function syncCroppedFaces(cfg)
faceDetector = vision.CascadeObjectDetector( ...
    'FrontalFaceCART', ...
    'MinSize', cfg.faceMinSize, ...
    'MergeThreshold', cfg.faceMergeThreshold);
cleanup = onCleanup(@() release(faceDetector));

subjectDirs = dir(cfg.photosDir);
subjectDirs = subjectDirs([subjectDirs.isdir]);
subjectDirs = subjectDirs(~ismember({subjectDirs.name}, {'.', '..'}));

for i = 1:numel(subjectDirs)
    label = subjectDirs(i).name;
    srcDir = fullfile(cfg.photosDir, label);
    dstDir = fullfile(cfg.croppedDir, label);
    if ~exist(dstDir, 'dir'), mkdir(dstDir); end

    if countImages(srcDir) == 0
        continue;
    end

    if countImages(dstDir) > 0
        continue;
    end

    files = imageDatastore(srcDir, ...
        'IncludeSubfolders', true, ...
        'FileExtensions', cfg.imageExtensions);
    for k = 1:numel(files.Files)
        img = readimage(files, k);
        [faceImg, ~, hasFace] = cropLargestFace(img, faceDetector);
        if hasFace
            imwrite(faceImg, fullfile(dstDir, sprintf('%05d.jpg', k)));
        end
    end
end
end

function [faceImg, bbox, hasFace] = cropLargestFace(img, faceDetector)
[bbox, hasFace] = detectLargestBBox(frameToGray(img), faceDetector);
if hasFace
    faceImg = cropByBBox(img, bbox);
else
    faceImg = img;
end
end

function gray = frameToGray(img)
if size(img, 3) == 3
    gray = rgb2gray(img);
else
    gray = img;
end
end

function [bbox, hasFace] = detectLargestBBox(grayFrame, faceDetector)
bboxes = step(faceDetector, grayFrame);
hasFace = ~isempty(bboxes);
if ~hasFace
    bbox = [];
    return;
end
areas = bboxes(:, 3) .* bboxes(:, 4);
[~, idx] = max(areas);
bbox = bboxToImageBounds(bboxes(idx, :), size(grayFrame));
end

function faceImg = cropByBBox(frame, bbox)
bbox = bboxToImageBounds(bbox, size(frame));
faceImg = imcrop(frame, bbox);
end

function bbox = bboxToImageBounds(bbox, frameSize)
height = frameSize(1);
width = frameSize(2);
x = max(1, round(bbox(1)));
y = max(1, round(bbox(2)));
w = max(1, round(bbox(3)));
h = max(1, round(bbox(4)));

if x > width
    x = width;
end
if y > height
    y = height;
end

w = min(w, width - x + 1);
h = min(h, height - y + 1);
bbox = [x, y, w, h];
end

function bbox = addPaddingToBBox(bbox, pad)
bbox = bbox + [-pad, -pad, 2 * pad, 2 * pad];
end

function display = createVideoDisplay(firstFrame, titleText)
figurePosition = videoDisplayPosition();
display.Figure = figure( ...
    'WindowStyle', 'normal', ...
    'Name', titleText, ...
    'Units', 'pixels', ...
    'Position', figurePosition, ...
    'NumberTitle', 'off', ...
    'MenuBar', 'none', ...
    'ToolBar', 'none', ...
    'Color', 'black', ...
    'CurrentCharacter', '0', ...
    'KeyPressFcn', @markEscape);
display.Axes = axes( ...
    'Parent', display.Figure, ...
    'Units', 'normalized', ...
    'Position', [0.05 0.08 0.9 0.87]);
display.Image = imshow(firstFrame, 'Parent', display.Axes);
title(display.Axes, titleText);
drawnow;
end

function position = videoDisplayPosition()
screenSize = get(0, 'ScreenSize');
width = 480;
height = 360;
margin = 24;
x = max(margin, screenSize(3) - width - margin);
y = max(margin, margin);
position = [x y width height];
end

function showVideoFrame(display, frame)
if isVideoDisplayOpen(display) && ishandle(display.Image)
    set(display.Image, 'CData', frame);
    drawnow limitrate;
end
end

function tf = isVideoDisplayOpen(display)
tf = isstruct(display) && isfield(display, 'Figure') && ishandle(display.Figure);
end

function tf = escapePressed(display)
tf = false;
if isVideoDisplayOpen(display)
    tf = double(get(display.Figure, 'CurrentCharacter')) == 27;
end
end

function markEscape(src, event)
if strcmp(event.Key, 'escape')
    set(src, 'CurrentCharacter', char(27));
end
end

function closeVideoDisplay(display)
if isVideoDisplayOpen(display)
    close(display.Figure);
end
end

function [label, displayName] = getOrCreatePersonLabel(cfg, personName)
people = readPeopleTable(cfg);
matched = find(strcmpi(people.Name, personName), 1);

if ~isempty(matched)
    label = string(people.Label(matched));
    displayName = string(people.Name(matched));
    return;
end

label = sprintf('p%03d', height(people) + 1);
displayName = personName;
people = [people; table(string(label), string(displayName), 'VariableNames', {'Label', 'Name'})];
writetable(people, cfg.peopleFile);
end

function removePersonImageFolder(parentDir, label)
label = string(label);
if isempty(regexp(label, '^p\d{3}$', 'once'))
    error('Refusing to delete folder for unexpected person label: %s.', label);
end

targetDir = fullfile(parentDir, label);
if exist(targetDir, 'dir')
    rmdir(targetDir, 's');
    fprintf('Removed folder: %s\n', targetDir);
end
end

function deleteModelIfPresent(cfg)
if exist(cfg.modelFile, 'file')
    delete(cfg.modelFile);
end
end

function people = readPeopleTable(cfg)
if exist(cfg.peopleFile, 'file')
    people = readtable(cfg.peopleFile, 'TextType', 'string');
else
    people = table(string.empty(0, 1), string.empty(0, 1), ...
        'VariableNames', {'Label', 'Name'});
end

if ~ismember('Label', people.Properties.VariableNames) || ~ismember('Name', people.Properties.VariableNames)
    people = table(string.empty(0, 1), string.empty(0, 1), ...
        'VariableNames', {'Label', 'Name'});
end
end

function name = lookupPersonName(people, label)
idx = find(people.Label == label, 1);
if isempty(idx)
    name = label;
else
    name = string(people.Name(idx));
end
end

function [label, confidence, margin, isKnown] = recognizeFaceImage(model, faceImg, cfg)
if isfield(model, 'modelType') && string(model.modelType) == "single-person-verifier"
    feature = activations(model.featureNet, faceImg, model.featureLayer, 'OutputAs', 'rows');
    feature = normalizeFeatureRows(feature);
    confidence = feature * model.templateFeatures';
    margin = 1;
    label = string(model.labels(1));
    isKnown = confidence >= model.singlePersonThreshold;
    return;
end

[predictedLabel, scoreVector] = classify(model.newnet, faceImg);
[confidence, margin] = recognitionConfidence(scoreVector);
label = string(predictedLabel);
isKnown = confidence >= cfg.confidenceThreshold && margin >= cfg.marginThreshold;
end

function comm = openMcuCommunication(cfg)
comm.Enabled = false;
comm.Link = [];

if ~cfg.commEnabled
    fprintf('MCU communication disabled.\n');
    return;
end

try
    comm.Link = SerialReceiver(cfg.bridgePort, cfg.bridgeStreamID);
    fprintf('MCU bridge communication connected on localhost:%d as %s.\n', ...
        cfg.bridgePort, cfg.bridgeStreamID);
    comm.Enabled = true;
catch ME
    fprintf('MCU communication unavailable. Recognition will continue without MCU link.\n');
    fprintf('Communication error: %s\n', ME.message);
end
end

function commands = readFaceRecognitionCommands(comm)
% READ FACE RECOGNITION COMMANDS
% Consumes pending bridge messages and returns valid event/training commands.
commands = struct('Type', {}, 'Message', {}, 'Argument', {});
if ~comm.Enabled || isempty(comm.Link)
    return;
end

while communicationHasData(comm)
    message = strtrim(readCommunication(comm));
    fprintf('MCU -> MATLAB: %s\n', message);

    command = parseFaceRecognitionCommand(message);
    if command.Type ~= "UNKNOWN"
        commands(end + 1) = command; %#ok<AGROW>
    end
end
end

function command = parseFaceRecognitionCommand(message)
message = strtrim(string(message));
command = struct('Type', "UNKNOWN", 'Message', message, 'Argument', "");

if isFaceRecognitionTrigger(message)
    command.Type = "EVENT";
    return;
end

[isTrainingCommand, personName] = parseTrainingCommand(message);
if isTrainingCommand
    command.Type = "TRAIN";
    command.Argument = personName;
end
end

function sendMcuPollResponse(comm, replyToMcu)
% SEND MCU POLL RESPONSE
% The bridge strips MCU: before writing POLL:0/1 to the serial MCU link.
if ~comm.Enabled || isempty(comm.Link)
    return;
end

response = formatMcuPollResponse(replyToMcu);
writeCommunication(comm, response);
fprintf('MATLAB -> MCU: %s\n', response);
end

function tf = isFaceRecognitionTrigger(message)
message = upper(strtrim(string(message)));
tf = message == "FAC:POLL:FAC" || message == "POLL" || ...
    endsWith(message, ":POLL") || ...
    message == "FAC:VIDEOREC" || message == "VIDEOREC" || ...
    endsWith(message, ":VIDEOREC");
end

function [tf, personName] = parseTrainingCommand(message)
message = strtrim(string(message));
upperMessage = upper(message);
personName = "";
prefixes = ["FAC:TRAIN:", "TRAIN:"];
tf = false;

for i = 1:numel(prefixes)
    prefix = prefixes(i);
    if startsWith(upperMessage, prefix)
        personName = extractAfter(message, strlength(prefix));
        personName = strtrim(personName);
        tf = true;
        return;
    end
end
end

function sendClientNotification(comm, notificationType, message)
% SEND CLIENT NOTIFICATION
% CLI: routes the warning to the client/GUI side through the shared bridge.
if ~comm.Enabled || isempty(comm.Link)
    return;
end

payload = "CLI:NOTIF:" + string(notificationType) + ":" + string(message);
writeCommunication(comm, payload);
fprintf('MATLAB -> Client: %s\n', payload);
end

function response = formatMcuPollResponse(replyToMcu)
response = "MCU:POLL:FAC:" + replyToMcu;
end

function tf = communicationHasData(comm)
tf = comm.Link.CheckForData();
end

function message = readCommunication(comm)
message = comm.Link.Read();
message = string(message);
end

function writeCommunication(comm, message)
comm.Link.Write(message);
end

function plotMode = trainingPlotMode(cfg)
if cfg.showTrainingProgress
    plotMode = 'training-progress';
else
    plotMode = 'none';
end
end

function net = getPretrainedAlexNet()
try
    net = alexnet;
catch ME
    if contains(ME.message, 'Deep Learning Toolbox Model for AlexNet Network') || ...
            contains(ME.message, 'support package')
        error(['AlexNet pretrained weights are not installed. Install the separate support package ', ...
            '"Deep Learning Toolbox Model for AlexNet Network" from MATLAB Add-Ons, then run training again. ', ...
            'Deep Learning Toolbox alone is not enough. Original error: %s'], ME.message);
    end
    rethrow(ME);
end
end

function [confidence, margin] = recognitionConfidence(scoreVector)
scores = sort(scoreVector, 'descend');
confidence = scores(1);
if numel(scores) >= 2
    margin = scores(1) - scores(2);
else
    margin = scores(1);
end
end

function features = normalizeFeatureRows(features)
features = double(features);
norms = sqrt(sum(features .^ 2, 2));
norms(norms == 0) = 1;
features = features ./ norms;
end

function appendAccessLog(cfg, name, label, confidence, action)
entry = table(datetime('now'), string(name), string(label), confidence, string(action), ...
    'VariableNames', {'Time', 'Name', 'Label', 'Confidence', 'Action'});

if exist(cfg.logFile, 'file')
    writetable(entry, cfg.logFile, 'WriteMode', 'append');
else
    writetable(entry, cfg.logFile);
end
end

function n = countImages(folderPath)
if ~exist(folderPath, 'dir')
    n = 0;
    return;
end

patterns = {'*.jpg', '*.jpeg', '*.png', '*.bmp'};
n = 0;
for i = 1:numel(patterns)
    n = n + numel(dir(fullfile(folderPath, patterns{i})));
end
end

function cleanupCamera(cam, faceDetector)
if ~isempty(cam)
    clear cam;
end
release(faceDetector);
end
