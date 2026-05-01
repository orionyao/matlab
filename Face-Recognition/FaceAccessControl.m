
function FaceAccessControl(action, personName)
% FaceAccessControl  Camera based face-recognition access control program.
%
% Usage:
%   FaceAccessControl                 % show menu
%   FaceAccessControl enroll "Alice"  % capture training images
%   FaceAccessControl train           % train CNN model
%   FaceAccessControl recognize       % start access-control recognition
%   FaceAccessControl auto "Alice"    % enroll, train, then recognize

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

    case "train"
        trainAccessModel(cfg);

    case "recognize"
        runAccessRecognition(cfg);

    case "auto"
        if strlength(string(personName)) == 0
            personName = input('Enter person name to enroll: ', 's');
        end
        enrollPerson(cfg, string(personName));
        trainAccessModel(cfg);
        runAccessRecognition(cfg);

    otherwise
        error('Unknown action: %s. Use enroll, train, recognize, or auto.', action);
end
end

function cfg = accessConfig()
cfg.photosDir = fullfile(pwd, 'photos');
cfg.croppedDir = fullfile(pwd, 'croppedfaces');
cfg.modelDir = fullfile(pwd, 'models');
cfg.modelFile = fullfile(cfg.modelDir, 'faceAccessNet.mat');
cfg.peopleFile = fullfile(cfg.modelDir, 'people.csv');
cfg.logFile = fullfile(pwd, 'access_log.csv');
cfg.inputSize = [227 227];
cfg.faceMinSize = [60 60];
cfg.faceMergeThreshold = 10;
cfg.bboxPad = 25;
cfg.imageExtensions = {'.jpg', '.jpeg', '.png', '.bmp'};
cfg.captureCount = 80;
cfg.captureEveryNFrames = 3;
cfg.capturePause = 0.15;
cfg.confidenceThreshold = 0.95;    % Higher more strangers are rejected.
cfg.marginThreshold = 0.25;        % Higher ambiguous matches are rejected.
cfg.singlePersonThreshold = 0.90;  % Higher stricter one-person access.
cfg.featureLayer = 'fc7';
cfg.minImagesPerPerson = 1;
cfg.maxEpochs = 5;
cfg.miniBatchSize = 32;
cfg.learningRate = 1e-5;
cfg.showTrainingProgress = false;

%% 
% facial-recognition side protocol
% Receives: "FAC:POLL" or "POLL"
% 
% 
% This matches the MCU/client-test message format without changing MCU code.
cfg.commEnabled = true;
cfg.commMode = "bridge";  % "bridge" SerialReceiver; "serial"  COM port.
cfg.bridgePort = 5002;
cfg.bridgeStreamID = "FAC";
cfg.commPort = "COM3";
cfg.commBaudRate = 115200;
cfg.commDefaultReply = "0";
%% 
end

function action = chooseAction()
fprintf('\n=== Face Access Control ===\n');
fprintf('1. Enroll person and capture training images\n');
fprintf('2. Train or update recognition model\n');
fprintf('3. Start camera access recognition\n');
fprintf('4. Enroll + train + start recognition\n');
choice = input('Choose action number: ', 's');

switch strtrim(choice)
    case '1'
        action = "enroll";
    case '2'
        action = "train";
    case '3'
        action = "recognize";
    case '4'
        action = "auto";
    otherwise
        error('Invalid choice.');
end
end

function ensureProjectFolders(cfg)
folders = {cfg.photosDir, cfg.croppedDir, cfg.modelDir};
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
if ~exist(cfg.modelFile, 'file')
    error('Model file was not found. Run FaceAccessControl train first.');
end

model = load(cfg.modelFile);
faceDetector = vision.CascadeObjectDetector( ...
    'FrontalFaceCART', ...
    'MinSize', cfg.faceMinSize, ...
    'MergeThreshold', cfg.faceMergeThreshold);
cam = webcam();
cleanup = onCleanup(@() cleanupCamera(cam, faceDetector));

previewFrame = snapshot(cam);
display = createVideoDisplay(previewFrame, 'Face access recognition - close to stop');
displayCleanup = onCleanup(@() closeVideoDisplay(display));

%% ================= COMMUNICATION AREA START =================
comm = openMcuCommunication(cfg);
lastMcuReply = "";
%% ================== COMMUNICATION AREA END ==================

lastLogTime = datetime('now') - seconds(10);
fprintf('Access recognition started. Confidence threshold: %.2f, margin threshold: %.2f.\n', ...
    cfg.confidenceThreshold, cfg.marginThreshold);

while isVideoDisplayOpen(display) && ~escapePressed(display)
    frame = snapshot(cam);
    [faceImg, bbox, hasFace] = cropLargestFace(frame, faceDetector);

    if ~hasFace
        annotated = insertText(frame, [10 10], 'Waiting for face...', ...
            'FontSize', 18, 'BoxColor', 'black', 'TextColor', 'white');
        %% 
        replyToMcu = cfg.commDefaultReply;
        lastMcuReply = handleMcuCommunication(comm, replyToMcu, lastMcuReply);
        %% 
        showVideoFrame(display, annotated);
        continue;
    end

    faceImg = imresize(faceImg, cfg.inputSize);
    [label, confidence, ~, isKnown] = recognizeFaceImage(model, faceImg, cfg);
    name = lookupPersonName(model.people, label);

    if isKnown
        color = 'green';
        doorAction = 'OPEN';
       
        replyToMcu = "0";
      
    else
        color = 'red';
        doorAction = 'LOCKED';
        name = "stranger";
      
        replyToMcu = "1";
        
    end

    annotated = insertObjectAnnotation(frame, 'rectangle', bbox, char(name), 'Color', color);
   
    lastMcuReply = handleMcuCommunication(comm, replyToMcu, lastMcuReply);
   
    showVideoFrame(display, annotated);

    if seconds(datetime('now') - lastLogTime) > 2
        appendAccessLog(cfg, name, label, confidence, doorAction);
        lastLogTime = datetime('now');
    end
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
display.Figure = figure( ...
    'WindowStyle', 'modal', ...
    'Name', titleText, ...
    'Units', 'normalized', ...
    'Position', [0.2 0.1 0.6 0.7], ...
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

%%
function comm = openMcuCommunication(cfg)
comm.Enabled = false;
comm.Mode = cfg.commMode;
comm.Link = [];

if ~cfg.commEnabled
    fprintf('MCU communication disabled.\n');
    return;
end

try
    if cfg.commMode == "bridge"
        comm.Link = SerialReceiver(cfg.bridgePort, cfg.bridgeStreamID);
        fprintf('MCU bridge communication connected on localhost:%d as %s.\n', ...
            cfg.bridgePort, cfg.bridgeStreamID);
    else
        comm.Link = serialport(cfg.commPort, cfg.commBaudRate);
        configureTerminator(comm.Link, "LF");
        flush(comm.Link);
        fprintf('MCU serial communication connected on %s @ %d.\n', ...
            cfg.commPort, cfg.commBaudRate);
    end
    comm.Enabled = true;
catch ME
    fprintf('MCU communication unavailable. Recognition will continue without MCU link.\n');
    fprintf('Communication error: %s\n', ME.message);
end
end

function lastMcuReply = handleMcuCommunication(comm, replyToMcu, lastMcuReply)
if ~comm.Enabled || isempty(comm.Link)
    return;
end

while communicationHasData(comm)
    message = strtrim(readCommunication(comm));
    fprintf('MCU -> MATLAB: %s\n', message);

    if message == "FAC:POLL" || message == "POLL" || endsWith(message, "FAC:POLL") || contains(message, "POLL")
        response = formatMcuPollResponse(comm, replyToMcu);
        writeCommunication(comm, response);
        lastMcuReply = replyToMcu;
        fprintf('MATLAB -> MCU: %s\n', response);
    end
end

end

function response = formatMcuPollResponse(comm, replyToMcu)
if comm.Mode == "bridge"
    response = "MCU:POLL:" + replyToMcu;
else
    response = "POLL:" + replyToMcu;
end
end

function tf = communicationHasData(comm)
if comm.Mode == "bridge"
    tf = comm.Link.CheckForData();
else
    tf = comm.Link.NumBytesAvailable > 0;
end
end

function message = readCommunication(comm)
if comm.Mode == "bridge"
    message = comm.Link.Read();
else
    message = readline(comm.Link);
end
message = string(message);
end

function writeCommunication(comm, message)
if comm.Mode == "bridge"
    comm.Link.Write(message);
else
    writeline(comm.Link, message);
end
end
%% 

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
