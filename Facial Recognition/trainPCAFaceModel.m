function model = trainPCAFaceModel(trainDir) % train an Eigenfaces-style PCA model from local face folders

    imageSize = [112 92]; % fixed face size, this keeps all training vectors consistent
    model = struct( ... % initialize model fields first, makes saves and loads more stable
        'method','PCA', ... % record method name, handy for debugging later
        'mu',[], ... % mean face vector goes here
        'coeff',[], ... % PCA basis vectors go here
        'trainFeatures',[], ... % projected features for all training images
        'labels',{{}}, ... % person label for each training sample
        'fileList',{{}}, ... % source file path for each sample
        'faceThumbs',{{}}, ... % RGB thumbnails for GUI preview
        'imageSize',imageSize, ... % save image size so recognition uses same one
        'explained',[], ... % variance explained per PCA component
        'keepDim',0, ... % number of kept PCA dimensions
        'distanceScale',1); % used to convert distance into a similarity-like score

    if nargin < 1 || isempty(trainDir) || ~exist(trainDir,'dir') % training folder must exist
        error('Training directory does not exist.'); % clear error message
    end

    folders = dir(trainDir); % read whole training folder
    folders = folders([folders.isdir]); % keep person folders only
    folders = folders(~ismember({folders.name},{'.','..','_preprocessed_cache'})); % skip system and cache folders

    X = []; % this will hold one face vector per row
    labels = {}; 
    fileList = {}; 
    faceThumbs = {}; 

    for i = 1:numel(folders) % loop over each person folder
        personName = folders(i).name; % folder name works as person label
        personFolder = fullfile(trainDir,personName); % full folder path
        images = localListImageFiles(personFolder); % collect image files inside this folder

        for j = 1:numel(images) % loop over every image of this person
            imagePath = fullfile(personFolder,images(j).name); % full image path
            try % preprocessing can fail on odd images, so keep it safe
                [faceGray,faceRGB] = preprocessFaceImage(imagePath,imageSize); % detect and normalize the face
            catch
                continue; % skip bad image quietly and keep training moving
            end
            if isempty(faceGray) % extra guard if preprocessing returned nothing useful
                continue; % skip this image
            end

            vector = faceGray(:)'; % flatten face into one row vector
            if any(~isfinite(vector)) % skip NaN or Inf data, PCA hates that
                continue; % bad numeric data, move on
            end

            X = [X; vector]; %#ok<AGROW> % add one training sample row
            labels{end+1,1} = personName; %#ok<AGROW> % save person label for this row
            fileList{end+1,1} = imagePath; %#ok<AGROW> % save original path for this row
            faceThumbs{end+1,1} = faceRGB; %#ok<AGROW> % save thumbnail for GUI match preview
        end
    end

    if size(X,1) < 2 % PCA needs at least two valid samples
        error('PCA training requires at least two valid training images.'); % clear explanation for user
    end

    mu = mean(X,1); % compute average face
    Xc = X - mu; % center all samples around mean face

    if all(abs(Xc(:)) < eps) % edge case, all faces are numerically almost identical
        coeff = eye(size(X,2),1); % degenerate one-direction basis, enough to keep code working
        trainFeatures = zeros(size(X,1),1); % all centered features collapse to zero
        explained = 100; % the one kept direction explains all available variance here
    else
        [~,S,V] = svd(Xc,'econ'); % SVD is stable and works nicely for PCA
        coeff = V; % right singular vectors are our PCA directions
        trainFeatures = Xc * coeff; % project all training faces into PCA space
        latent = (diag(S).^2) ./ max(size(Xc,1)-1,1); % convert singular values into variance estimate
        totalLatent = sum(latent); % total variance for normalization
        if totalLatent <= eps % guard division by zero in weird edge cases
            explained = zeros(size(latent)); % no meaningful variance to report
        else
            explained = 100 * latent / totalLatent; % convert to percentage, easier to read
        end
    end

    keepDim = find(cumsum(explained) >= 95,1,'first'); % keep enough dimensions to explain 95 percent variance
    if isempty(keepDim) % fallback if explained is odd or empty
        keepDim = min(size(coeff,2),max(1,size(X,1)-1)); % choose a safe positive dimension count
    end
    keepDim = max(1,min(keepDim,size(coeff,2))); % clamp final dimension count into legal range

    coeff = coeff(:,1:keepDim); % keep only the needed PCA basis vectors
    trainFeatures = trainFeatures(:,1:keepDim); % keep matching feature dimensions too

    model.mu = mu; % save mean face
    model.coeff = coeff; % save PCA basis
    model.trainFeatures = trainFeatures; % save projected training features
    model.labels = labels; % save labels
    model.fileList = fileList; % save file paths
    model.faceThumbs = faceThumbs; % save thumbnails for GUI
    model.explained = explained(:); % save explained variance as column
    model.keepDim = keepDim; % save final kept dimension count
    model.distanceScale = localEstimateDistanceScale(trainFeatures); % save score scaling factor for recognition
end

function files = localListImageFiles(folderPath) % collect normal image files from one folder
    files = [dir(fullfile(folderPath,'*.jpg')); ... 
             dir(fullfile(folderPath,'*.jpeg')); ...
             dir(fullfile(folderPath,'*.png')); ...
             dir(fullfile(folderPath,'*.bmp'))]; 
end

function scale = localEstimateDistanceScale(features) % estimate a useful distance scale for score conversion
    if size(features,1) < 2 % with fewer than 2 samples, distances do not mean much
        scale = 1; % simple safe fallback
        return; % nothing else to compute
    end

    distances = []; % store pairwise distances here
    for i = 1:size(features,1)-1 % compare each sample with the ones after it
        diffs = features(i+1:end,:) - features(i,:); % difference vectors in PCA space
        distances = [distances; sqrt(sum(diffs.^2,2))]; %#ok<AGROW> % Euclidean distances, one column
    end

    distances = distances(distances > 0 & isfinite(distances)); % drop zeros and weird numeric values
    if isempty(distances) % if all distances collapsed
        scale = 1; % fallback keeps score formula alive
    else
        scale = median(distances); % median is robust and works well for rough thresholding
    end
end
