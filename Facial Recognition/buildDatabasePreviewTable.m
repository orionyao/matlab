function T = buildDatabasePreviewTable(trainDir) % count how many face images each person has

    folders = dir(trainDir); % read everything in training folder, both files and folders
       folders = folders([folders.isdir]); % keep folders only, because each folder is one person
    folders = folders(~ismember({folders.name},{'.','..','_preprocessed_cache'})); % skip system and cache folders

    names = {}; % collect person names here
    counts = []; % collect image counts here

    for i = 1:numel(folders) % walk through each person's folder
        personFolder = fullfile(trainDir,folders(i).name); % build full folder path
        imgs = [dir(fullfile(personFolder,'*.jpg')); ... % count jpg files
                dir(fullfile(personFolder,'*.jpeg')); ... % count jpeg files
                  dir(fullfile(personFolder,'*.png')); ... % count png files
                dir(fullfile(personFolder,'*.bmp'))]; % count bmp files too
        names{end+1,1} = folders(i).name; %#ok<AGROW> % save folder name as person name
           counts(end+1,1) = numel(imgs); %#ok<AGROW> % save how many images this person has
    end

    if isempty(names) % when training database is still empty
        T = table(string.empty(0,1),zeros(0,1),'VariableNames',{'Person','Images'}); % return an empty but valid table
    else % normal case, we have at least one person
        T = table(string(names),counts,'VariableNames',{'Person','Images'}); % build summary table for GUI
    end
end
