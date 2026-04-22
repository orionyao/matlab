function savedFiles = savePersonImages(trainDir,personName,filePaths) % save selected images into one person's folder

    if nargin < 3 || isempty(filePaths) % we need at least one image path
        error('No input images were provided.'); % stop early with a clear message
    end

    if ischar(filePaths) || isstring(filePaths) % one path can come in as text
        filePaths = cellstr(filePaths); % normalize it into cell array
    end

    cleanName = strtrim(personName); % trim spaces to keep folder names clean
    cleanName = regexprep(cleanName,'[<>:"/\\|?*]+','_'); % replace illegal Windows chars
    cleanName = regexprep(cleanName,'\s+','_'); % spaces become underscores, easier for file paths
    if isempty(cleanName) % if name becomes empty after cleaning
        error('Person name is empty or invalid.'); % fail with a readable reason
    end

    personFolder = fullfile(trainDir,cleanName); % each person gets one folder
    if ~exist(personFolder,'dir') % create folder if person is new
        mkdir(personFolder); % make the folder now
    end

    imageFiles = [dir(fullfile(personFolder,'*.jpg')); ... % count existing jpg files
                   dir(fullfile(personFolder,'*.jpeg')); ... % count existing jpeg files
                   dir(fullfile(personFolder,'*.png')); ... % count existing png files
                  dir(fullfile(personFolder,'*.bmp'))]; % count existing bmp files
    nextIndex = numel(imageFiles) + 1; % next file index continues from what already exists

    savedFiles = cell(numel(filePaths),1); % return saved paths in case caller wants them
    for i = 1:numel(filePaths) % save each selected image one by one
        if ~isfile(filePaths{i}) % validate source path first
            error('Input image does not exist: %s',filePaths{i}); % readable error if source is broken
        end
        [~,~,ext] = fileparts(filePaths{i}); % keep original file extension
         targetFile = fullfile(personFolder,sprintf('%03d%s',nextIndex,lower(ext))); % clean sequential file name
       copyfile(filePaths{i},targetFile); % copy into training database
        savedFiles{i} = targetFile; % remember saved path
        nextIndex = nextIndex + 1; % increment for next image
    end
end
