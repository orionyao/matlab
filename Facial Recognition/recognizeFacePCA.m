function [label,score,faceRGB,matchedImg] = recognizeFacePCA(testImagePath,model,threshold)

    if nargin < 3 || isempty(threshold) % caller can skip threshold, app has a default
        threshold = 0.95; % keep strict access threshold by default
    end

    label = 'Unknown'; % default label if no confident match is found
    score = 0; % default similarity score
    matchedImg = []; % default matched image stays empty for unknown faces

    [faceGray,faceRGB] = preprocessFaceImage(testImagePath,model.imageSize); % normalize scan image same way as training images
    feature = (faceGray(:)' - model.mu) * model.coeff; % project scanned face into PCA space

    if isempty(model.trainFeatures) % extra guard for broken or empty models
        return; % keep defaults and exit
    end

    diffs = model.trainFeatures - feature; % compare scan feature against every stored feature
    distances = sqrt(sum(diffs.^2,2)); % Euclidean distance is enough for this prototype
    [minDist,idx] = min(distances); e

    if isfield(model,'distanceScale') && ~isempty(model.distanceScale) && isfinite(model.distanceScale) % use saved scale when available
        scale = model.distanceScale; % best case, model already knows a good scale
    else
        scale = localEstimateDistanceScale(model.trainFeatures); % backward compatibility for old saved models
    end
    scale = max(scale,eps);
    score = exp(-double(minDist) / scale); % turn distance into a 0-to-1-ish similarity score

    if score >= threshold % only accept match when score beats threshold
        label = model.labels{idx}; % nearest label becomes recognized user
        if isfield(model,'faceThumbs') && numel(model.faceThumbs) >= idx % GUI preview needs a thumbnail
            matchedImg = model.faceThumbs{idx}; % show matched known face in GUI
        end
    end
end

function scale = localEstimateDistanceScale(features) % helper for old models missing distanceScale
    if isempty(features) || size(features,1) < 2 % not enough samples for good statistics
        scale = 1; % safe fallback
        return; % stop here
    end

    distances = []; % collect pairwise distances
    for i = 1:size(features,1)-1 % compare every sample with later samples
        diffs = features(i+1:end,:) - features(i,:); % difference vectors in PCA space
        distances = [distances; sqrt(sum(diffs.^2,2))]; %#ok<AGROW> % Euclidean distances
    end

    distances = distances(distances > 0 & isfinite(distances)); % clean invalid values
    if isempty(distances) % if all samples basically overlap
        scale = 1; % safe fallback
    else
        scale = median(distances); % median gives a stable rough scale
    end
end
