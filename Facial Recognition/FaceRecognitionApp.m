classdef FaceRecognitionApp < matlab.apps.AppBase % main app class, this is the GUI shell

    properties (Access = public) % public UI handles, App Designer style likes this layout
        UIFigure matlab.ui.Figure % main window, this is the whole app frame
        GridLayout matlab.ui.container.GridLayout % outer layout, keeps stuff in place
        LeftPanel matlab.ui.container.Panel % left side for buttons and inputs
        RightPanel matlab.ui.container.Panel % right side for previews and result
        TitleLabel matlab.ui.control.Label % top title text
        NameEditFieldLabel matlab.ui.control.Label % label for person name
        NameEditField matlab.ui.control.EditField % input box for new face name
        AddNewFaceButton matlab.ui.control.Button % button to add face images
        FaceRememberButton matlab.ui.control.Button % button to train PCA model
        ScanFaceButton matlab.ui.control.Button % button to pick one image for scan
        StartRecognizeButton matlab.ui.control.Button % button to start recognition
        RefreshDBButton matlab.ui.control.Button % button to refresh local database view
        ThresholdEditFieldLabel matlab.ui.control.Label % label for threshold box
        ThresholdEditField matlab.ui.control.NumericEditField % threshold input
        StatusTextArea matlab.ui.control.TextArea % log area, shows what app is doing
        DBTable matlab.ui.control.Table % small table for database summary
        OriginalAxes matlab.ui.control.UIAxes % shows picked image
        FaceAxes matlab.ui.control.UIAxes % shows cropped face
        ResultAxes matlab.ui.control.UIAxes % shows matched face from database
        ResultLabel matlab.ui.control.Label % big result text for pass or deny
        ScannedFileLabel matlab.ui.control.Label % shows current picked file
    end

    properties (Access = private) % app state, normal users do not touch this
        projectRoot % project folder, used to find local files
        trainDir % training database folder, this stores known faces
        modelDir % model folder, this stores the PCA model
        currentScanFile = '' % picked image path, this is the face we want to check
        pcaModel = [] % PCA model in memory, loaded or trained at runtime
    end

    methods (Access = private)

        function startupFcn(app) % runs once when the app starts up
            app.projectRoot = fileparts(mfilename('fullpath')); % get current project folder, keeps paths simple
            app.trainDir = fullfile(app.projectRoot,'training_database'); % known faces live here
            app.modelDir = fullfile(app.projectRoot,'models'); % trained PCA file lives here

            if ~exist(app.trainDir,'dir') % make training folder if it does not exist yet
                mkdir(app.trainDir); % create it so user can save faces right away
            end
            if ~exist(app.modelDir,'dir') % make model folder if it does not exist yet
                mkdir(app.modelDir); % create it so training can save model file
            end

            app.updateStatus('App started.'); % write a startup log, feels friendlier
            app.refreshDatabaseTable(); % show who is already in the database
            app.loadExistingModel(); % try loading old PCA model if user trained before
        end

        function updateStatus(app,msg) % helper to append one line into the log box
            stamp = char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')); % readable timestamp, easier to debug
            oldVal = app.StatusTextArea.Value; % read old log first, so we can keep history
            if ischar(oldVal) % sometimes MATLAB gives plain char, not cell
                oldVal = {oldVal}; % turn it into cell array, easier to stack
            end
            if isempty(oldVal) % first run can be empty
                oldVal = {}; % keep shape clean
            end
            app.StatusTextArea.Value = [{[stamp '  ' msg]}; oldVal]; % newest line goes on top, easier to notice
            drawnow; % force UI refresh, so the log shows immediately
        end

        function refreshDatabaseTable(app) % rebuild database summary table
            app.DBTable.Data = buildDatabasePreviewTable(app.trainDir); % simple helper does the counting work
        end

        function loadExistingModel(app) % load PCA model from disk if it exists
            modelPath = fullfile(app.modelDir,'pca_model.mat'); % fixed model path, keeps project tidy
            if exist(modelPath,'file') % only load when file is really there
                s = load(modelPath); % MAT file returns a struct
                if isfield(s,'model') % make sure the variable name is correct
                    app.pcaModel = s.model; % keep the model in memory for fast recognition
                    app.updateStatus('Loaded existing PCA model.'); % tell user it worked
                end
            end
        end

        function [decisionText, decisionColor, decisionFlag] = evaluateAccess(app,label,score) % one small rule block for door logic
            threshold = app.ThresholdEditField.Value; % read current threshold from GUI
            if strcmpi(label,'Unknown') || score < threshold % unknown face or too low score means deny
                decisionText = sprintf('Warning / Deny | User: %s | Similarity: %.4f',label,score); % explicit security message
                decisionColor = [0.85 0.20 0.20]; % red means risky, very obvious
                decisionFlag = 'WARNING'; % short flag for log text
            else % score passed the line, so treat as allowed
                decisionText = sprintf('Pass | User: %s | Similarity: %.4f',label,score); % access granted text
                decisionColor = [0.10 0.55 0.20]; % green means safe to pass
                decisionFlag = 'PASS'; % short flag for log text
            end
        end

        function AddNewFaceButtonPushed(app,~) % save 1 to 3 images for a new or existing person
            personName = strtrim(app.NameEditField.Value); % read user input and trim spaces
            if isempty(personName) % name is required, otherwise folder name is messy
                uialert(app.UIFigure,'Please input person name first.','Missing Name'); % small warning dialog
                return; % stop here, nothing else to do
            end

            [files,path] = uigetfile({'*.jpg;*.jpeg;*.png;*.bmp','Image Files'}, ... % only show common image types
                'Select 1 to 3 face images','MultiSelect','on'); % user can add a few face shots at once
            if isequal(files,0) % user canceled, just leave quietly
                return; % no action needed
            end
            if ischar(files) % one file comes back as char, not cell
                files = {files}; % normalize format, keeps later code simple
            end
            if numel(files) > 3 % user asked for simple version, so cap it at 3
                uialert(app.UIFigure,'Please select at most 3 images.','Too Many Images'); % clear message
                return; % stop to enforce the rule
            end

            try % file copy can fail, so wrap it safely
                savePersonImages(app.trainDir,personName,fullfile(path,files)); % helper saves them into training database
                app.refreshDatabaseTable(); % update table right after adding new data
                app.updateStatus(sprintf('Added %d face image(s) for %s.',numel(files),personName)); % tell user what happened
            catch ME % if copy or path fails, show the reason
                app.updateStatus(['Add new face failed: ' ME.message]); % log it for later checking
                uialert(app.UIFigure,ME.message,'Add New Face Failed'); % pop a dialog too, so user notices
            end
        end

        function FaceRememberButtonPushed(app,~) % train and save PCA model
            app.updateStatus('Starting PCA training...'); % nice feedback before heavy work
            try % training may fail if there are too few valid images
                model = trainPCAFaceModel(app.trainDir); % build PCA model from current database
                save(fullfile(app.modelDir,'pca_model.mat'),'model'); % save model so app can reuse it later
                app.pcaModel = model; % keep latest model in memory too
                app.updateStatus(sprintf('Face remember done. keepDim=%d',model.keepDim)); % small training summary
            catch ME % show training issues instead of crashing
                app.updateStatus(['Face remember failed: ' ME.message]); % log first, useful for debugging
                uialert(app.UIFigure,ME.message,'Face Remember Failed'); % then tell the user
            end
        end

        function ScanFaceButtonPushed(app,~) % pick one file directly, no test folder anymore
            [file,path] = uigetfile({'*.jpg;*.jpeg;*.png;*.bmp','Image Files'}, ... % open a normal file picker
                'Select one face image to scan'); % user picks the face to check
            if isequal(file,0) % canceled means keep current state
                return; % no need to log a cancel
            end

            app.currentScanFile = fullfile(path,file); % remember picked file path for recognition step
            app.ScannedFileLabel.Text = ['Scanned File: ' app.currentScanFile]; % show chosen file on screen

            img = imread(app.currentScanFile); % read image now, so user sees it immediately
            imshow(img,'Parent',app.OriginalAxes); % show original image in preview panel
            title(app.OriginalAxes,'Original Image'); % simple title so user knows what panel is what

            cla(app.FaceAxes); % clear old cropped face, avoids confusion
            title(app.FaceAxes,'Detected Face'); % restore title after clear
            cla(app.ResultAxes); % clear old matched result too
            title(app.ResultAxes,'Matched Training Face'); % restore title after clear

            app.ResultLabel.Text = 'Access: waiting for recognition'; % reset result line, feels cleaner
            app.ResultLabel.FontColor = [0.20 0.20 0.20]; % neutral color before decision
            app.updateStatus(['Picked scan image: ' app.currentScanFile]); % add a log line so flow is traceable
        end

        function StartRecognizeButtonPushed(app,~) % run PCA recognition on the chosen file
            if isempty(app.currentScanFile) || ~isfile(app.currentScanFile) % no image picked means nothing to scan
                uialert(app.UIFigure,'Please click Scan Face and choose one image first.','No Scan Image'); % guide user
                return; % stop early, otherwise helper will error
            end
            if isempty(app.pcaModel) % model is required before recognition
                uialert(app.UIFigure,'Please click Face Remember first.','No PCA Model'); % explain next step
                return; % stop until model exists
            end

            try % recognition path should be safe and user-friendly
                [label,score,faceImg,matchedImg] = recognizeFacePCA(app.currentScanFile,app.pcaModel,app.ThresholdEditField.Value); % run actual PCA matching
            catch ME % catch helper issues cleanly
                app.updateStatus(['Recognition failed: ' ME.message]); % log raw error
                uialert(app.UIFigure,ME.message,'Recognition Failed'); % surface it in the GUI too
                return; % stop here, nothing valid to display
            end

            imshow(faceImg,'Parent',app.FaceAxes); % show cropped face used for matching
            title(app.FaceAxes,'Detected Face'); % keep title visible

            if ~isempty(matchedImg) % only show match when we really have one
                imshow(matchedImg,'Parent',app.ResultAxes); % show matched known face
            else
                cla(app.ResultAxes); % if unknown, clear result panel so it does not mislead
            end
            title(app.ResultAxes,'Matched Training Face'); % keep title stable either way

            [decisionText,decisionColor,decisionFlag] = app.evaluateAccess(label,score); % convert similarity into door decision
            app.ResultLabel.Text = ['Access: ' decisionText]; % big readable result for the prototype
            app.ResultLabel.FontColor = decisionColor; % red or green is easier to read fast
            app.updateStatus(sprintf('[%s] %s => %s (%.4f, threshold=%.2f)', ... % detailed log line for later review
                decisionFlag,app.currentScanFile,label,score,app.ThresholdEditField.Value));
        end

        function RefreshDBButtonPushed(app,~) % small helper button to refresh local stats and model view
            app.refreshDatabaseTable(); % recount files in training folders
            app.loadExistingModel(); % reload saved PCA model if needed
            app.updateStatus('Database info refreshed.'); % tell user refresh finished
        end

        function createComponents(app) % build GUI manually, but still in App Designer style
            app.UIFigure = uifigure('Visible','off'); % create window hidden first, avoids visual flicker
            app.UIFigure.Position = [100 100 1240 760]; % basic window size for desktop use
            app.UIFigure.Name = 'Facial recognition'; % app title requested by user

            app.GridLayout = uigridlayout(app.UIFigure,[2 2]); % outer layout, one title row and one content row
            app.GridLayout.RowHeight = {60,'1x'}; % small title row, big content row
            app.GridLayout.ColumnWidth = {360,'1x'}; % left for controls, right for previews

            app.TitleLabel = uilabel(app.GridLayout); % top banner label
            app.TitleLabel.Layout.Row = 1; % place on first row
            app.TitleLabel.Layout.Column = [1 2]; % span both columns
            app.TitleLabel.Text = 'Facial recognition'; % short clean title
            app.TitleLabel.FontSize = 24; % make it stand out a bit
            app.TitleLabel.FontWeight = 'bold'; % bold looks more product-like
            app.TitleLabel.HorizontalAlignment = 'center'; % center keeps it balanced

            app.LeftPanel = uipanel(app.GridLayout); % control panel block
            app.LeftPanel.Layout.Row = 2; % second row
            app.LeftPanel.Layout.Column = 1; % left column
            app.LeftPanel.Title = 'Control'; % simple panel title

            leftGrid = uigridlayout(app.LeftPanel,[11 2]); % inner grid for controls
            leftGrid.RowHeight = {22,30,35,35,35,22,35,140,22,120,35}; % practical heights, not too fancy
            leftGrid.ColumnWidth = {120,'1x'}; % label and field/button split
            leftGrid.Padding = [10 10 10 10]; % some breathing room
            leftGrid.RowSpacing = 6; % little spacing feels cleaner
            leftGrid.ColumnSpacing = 6; % same idea for columns

            app.NameEditFieldLabel = uilabel(leftGrid,'Text','Face Name'); % label for face name input
            app.NameEditFieldLabel.Layout.Row = 1; % top row in left panel
            app.NameEditFieldLabel.Layout.Column = 1; % first column

            app.NameEditField = uieditfield(leftGrid,'text'); % text box for person name
            app.NameEditField.Layout.Row = 1; % same row as label
            app.NameEditField.Layout.Column = 2; % second column

            app.AddNewFaceButton = uibutton(leftGrid,'push', ... % add face button
                'Text','Add New Face', ... % requested new button name
                'ButtonPushedFcn',@(btn,event)AddNewFaceButtonPushed(app,event)); % call save logic
            app.AddNewFaceButton.Layout.Row = 2; % second row
            app.AddNewFaceButton.Layout.Column = [1 2]; % span both columns

            app.FaceRememberButton = uibutton(leftGrid,'push', ... % train button
                'Text','Face Remember', ... % requested new button name
                'ButtonPushedFcn',@(btn,event)FaceRememberButtonPushed(app,event)); % call PCA training
            app.FaceRememberButton.Layout.Row = 3; % third row
            app.FaceRememberButton.Layout.Column = [1 2]; % full width button

            app.ScanFaceButton = uibutton(leftGrid,'push', ... % file picker button
                'Text','Scan Face', ... % requested new button name
                'ButtonPushedFcn',@(btn,event)ScanFaceButtonPushed(app,event)); % open image picker
            app.ScanFaceButton.Layout.Row = 4; % fourth row
            app.ScanFaceButton.Layout.Column = [1 2]; % full width button

            app.StartRecognizeButton = uibutton(leftGrid,'push', ... % recognition trigger
                'Text','Start Recognize', ... % requested new button name
                'ButtonPushedFcn',@(btn,event)StartRecognizeButtonPushed(app,event)); % run PCA scan
            app.StartRecognizeButton.Layout.Row = 5; % fifth row
            app.StartRecognizeButton.Layout.Column = [1 2]; % full width button

            app.ThresholdEditFieldLabel = uilabel(leftGrid,'Text','Access Threshold'); % threshold label
            app.ThresholdEditFieldLabel.Layout.Row = 6; % sixth row
            app.ThresholdEditFieldLabel.Layout.Column = 1; % label column

            app.ThresholdEditField = uieditfield(leftGrid,'numeric'); % numeric box for similarity threshold
            app.ThresholdEditField.Layout.Row = 6; % same row as threshold label
            app.ThresholdEditField.Layout.Column = 2; % input column
            app.ThresholdEditField.Limits = [0 1]; % score is probability-like, so 0 to 1 makes sense
            app.ThresholdEditField.Value = 0.95; % keep the strict door access threshold user asked for

            app.ScannedFileLabel = uilabel(leftGrid); % label to show selected scan file
            app.ScannedFileLabel.Layout.Row = 8; % bigger row so long file path can wrap
            app.ScannedFileLabel.Layout.Column = [1 2]; % use full width for paths
            app.ScannedFileLabel.Text = 'Scanned File: none'; % default text before user picks an image
            app.ScannedFileLabel.WordWrap = 'on'; % long Windows paths need wrapping

            app.DBTable = uitable(leftGrid); % table for person/image counts
            app.DBTable.Layout.Row = 10; % lower part of the left panel
            app.DBTable.Layout.Column = [1 2]; % span both columns
            app.DBTable.ColumnName = {'Person','Images'}; % clear column labels

            app.RefreshDBButton = uibutton(leftGrid,'push', ... % refresh summary button
                'Text','Refresh Database', ... % simpler name for this version
                'ButtonPushedFcn',@(btn,event)RefreshDBButtonPushed(app,event)); % refresh action
            app.RefreshDBButton.Layout.Row = 11; % bottom row
            app.RefreshDBButton.Layout.Column = [1 2]; % full width button

            app.RightPanel = uipanel(app.GridLayout); % preview and result panel
            app.RightPanel.Layout.Row = 2; % second row
            app.RightPanel.Layout.Column = 2; % right side
            app.RightPanel.Title = 'Preview & Result'; % plain and clear

            rightGrid = uigridlayout(app.RightPanel,[4 2]); % right side layout
            rightGrid.RowHeight = {'1x','1x',40,170}; % image rows then result then log
            rightGrid.ColumnWidth = {'1x','1x'}; % two preview columns
            rightGrid.Padding = [10 10 10 10]; % comfortable spacing
            rightGrid.RowSpacing = 8; % small gaps
            rightGrid.ColumnSpacing = 8; % small gaps

            app.OriginalAxes = uiaxes(rightGrid); % original image panel
            app.OriginalAxes.Layout.Row = 1; % top row
            app.OriginalAxes.Layout.Column = 1; % left side
            title(app.OriginalAxes,'Original Image'); % panel title

            app.FaceAxes = uiaxes(rightGrid); % cropped face panel
            app.FaceAxes.Layout.Row = 1; % top row
            app.FaceAxes.Layout.Column = 2; % right side
            title(app.FaceAxes,'Detected Face'); % panel title

            app.ResultAxes = uiaxes(rightGrid); % matched database face panel
            app.ResultAxes.Layout.Row = 2; % second row
            app.ResultAxes.Layout.Column = [1 2]; % wider view looks nicer here
            title(app.ResultAxes,'Matched Training Face'); % panel title

            app.ResultLabel = uilabel(rightGrid); % big access result text
            app.ResultLabel.Layout.Row = 3; % below image panels
            app.ResultLabel.Layout.Column = [1 2]; % centered across full width
            app.ResultLabel.Text = 'Access: waiting for scan'; % neutral default state
            app.ResultLabel.FontSize = 16; % big enough to read quickly
            app.ResultLabel.FontWeight = 'bold'; % bold gives dashboard feeling
            app.ResultLabel.HorizontalAlignment = 'center'; % centered result looks cleaner

            app.StatusTextArea = uitextarea(rightGrid); % activity log box
            app.StatusTextArea.Layout.Row = 4; % bottom area
            app.StatusTextArea.Layout.Column = [1 2]; % full width log
            app.StatusTextArea.Editable = 'off'; % logs should not be editable

            app.UIFigure.Visible = 'on'; % show the app only after everything is ready
        end
    end

    methods (Access = public)

        function app = FaceRecognitionApp % constructor, MATLAB runs this to create the app
            createComponents(app); % build all UI parts first
            registerApp(app,app.UIFigure); % register app with MATLAB app system
            runStartupFcn(app,@(app)startupFcn(app)); % then run startup logic
            if nargout == 0 % common App Designer pattern, no output means clean temp variable
                clear app; % keep workspace tidy
            end
        end

        function delete(app) % destructor, closes window cleanly
            if ~isempty(app.UIFigure) && isvalid(app.UIFigure) % check handle before deleting, avoids warnings
                delete(app.UIFigure); % close the app window
            end
        end
    end
end
