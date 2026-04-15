classdef ResidentRecognitionApp < matlab.apps.AppBase

    properties (Access = public)
        UIFigure                 matlab.ui.Figure
        TitleLabel               matlab.ui.control.Label

        LeftPanel                matlab.ui.container.Panel
        RightPanel               matlab.ui.container.Panel

        LoadTrainDBButton        matlab.ui.control.Button
        LoadTestDBButton         matlab.ui.control.Button
        StartRecognitionButton   matlab.ui.control.Button
        ResetButton              matlab.ui.control.Button

        TestAxes                 matlab.ui.control.UIAxes
        MatchAxes                matlab.ui.control.UIAxes

        ResultLabel              matlab.ui.control.Label
        StatusTextArea           matlab.ui.control.TextArea
    end

    properties (Access = private)
        TrainDatabasePath char = ''
        TestDatabasePath char = ''
        OutputName char = ''
    end

    methods (Access = private)

        function updateStatus(app, msg)
            oldText = app.StatusTextArea.Value;
            if ischar(oldText)
                oldText = {oldText};
            end
            app.StatusTextArea.Value = [{msg}; oldText];
        end

        function groupID = mapOutputToGroup(~, outputName)
            groupID = '0';

            switch outputName
                case {'1.jpg','2.jpg'}
                    groupID = '1';
                case {'3.jpg','4.jpg'}
                    groupID = '2';
                case {'5.jpg','6.jpg'}
                    groupID = '3';
                case {'7.jpg','8.jpg'}
                    groupID = '4';
                case {'9.jpg','10.jpg'}
                    groupID = '5';
                case {'11.jpg','12.jpg'}
                    groupID = '6';
                case {'13.jpg','14.jpg'}
                    groupID = '7';
                case {'15.jpg','16.jpg'}
                    groupID = '8';
                case {'17.jpg','18.jpg'}
                    groupID = '9';
                case {'19.jpg','20.jpg'}
                    groupID = '10';
                case {'21.jpg'}
                    groupID = '11';
                otherwise
                    groupID = '0';
            end
        end

        function loadTrainDatabase(app)
            folder = uigetdir(pwd, 'Select Training Face Database');
            if isequal(folder, 0)
                app.updateStatus('Training database selection cancelled.');
                return;
            end

            app.TrainDatabasePath = folder;
            app.ResultLabel.Text = 'Status: Training Database Loaded';
            app.ResultLabel.FontColor = [0 0.6 0];
            app.updateStatus(['Training database selected: ' folder]);
        end

        function loadTestDatabase(app)
            folder = uigetdir(pwd, 'Select Test Face Database');
            if isequal(folder, 0)
                app.updateStatus('Test database selection cancelled.');
                return;
            end

            app.TestDatabasePath = folder;
            app.ResultLabel.Text = 'Status: Test Database Loaded';
            app.ResultLabel.FontColor = [0 0.45 0.74];
            app.updateStatus(['Test database selected: ' folder]);
        end

        function startRecognition(app)
            if isempty(app.TrainDatabasePath)
                uialert(app.UIFigure, 'Please select the training database first.', 'Warning');
                return;
            end

            if isempty(app.TestDatabasePath)
                uialert(app.UIFigure, 'Please select the test database first.', 'Warning');
                return;
            end

            prompt = {'Enter the test image number:'};
            dlgTitle = 'Input of PCA-Based Face Recognition System';
            numLines = 1;
            defaultAns = {'1'};
            answer = inputdlg(prompt, dlgTitle, numLines, defaultAns);

            if isempty(answer)
                app.updateStatus('Recognition cancelled.');
                return;
            end

            try
                testIndex = strtrim(char(answer));
                testImagePath = fullfile(app.TestDatabasePath, [testIndex '.jpg']);

                if ~isfile(testImagePath)
                    error('Test image does not exist: %s', testImagePath);
                end

                testImg = imread(testImagePath);

                % GUI only calls external algorithm files
                T = CreateDatabase(app.TrainDatabasePath);
                [m, A, Eigenfaces, ~] = EigenfaceCore(T);
                app.OutputName = Recognition(testImagePath, m, A, Eigenfaces);

                % If external Recognition.m supports Unknown
                if strcmp(app.OutputName, 'Unknown')
                    cla(app.MatchAxes);
                    title(app.MatchAxes, 'No Match');

                    imshow(testImg, 'Parent', app.TestAxes);
                    title(app.TestAxes, 'Test Image');

                    app.ResultLabel.Text = 'Recognition Result: Unknown Visitor';
                    app.ResultLabel.FontColor = [0.8 0 0];
                    uialert(app.UIFigure, 'No reliable match found.', 'Recognition Warning');
                    app.updateStatus('Recognition result: Unknown visitor.');
                    return;
                end

                matchedImagePath = fullfile(app.TrainDatabasePath, app.OutputName);

                if ~isfile(matchedImagePath)
                    error('Matched image does not exist: %s', matchedImagePath);
                end

                matchedImg = imread(matchedImagePath);

                imshow(testImg, 'Parent', app.TestAxes);
                title(app.TestAxes, 'Test Image');

                imshow(matchedImg, 'Parent', app.MatchAxes);
                title(app.MatchAxes, 'Matched Image');

                predictedGroup = app.mapOutputToGroup(app.OutputName);

                if strcmp(testIndex, predictedGroup)
                    app.ResultLabel.Text = 'Recognition Result: Recognition Successful';
                    app.ResultLabel.FontColor = [0 0.6 0];
                    app.updateStatus(['Recognition successful. Matched file: ' app.OutputName]);
                else
                    app.ResultLabel.Text = 'Recognition Result: Identity Mismatch';
                    app.ResultLabel.FontColor = [0.85 0.33 0.10];
                    uialert(app.UIFigure, 'No matching account found.', 'Mismatch Warning');
                    app.updateStatus(['Identity mismatch. Matched file: ' app.OutputName]);
                end

            catch ME
                uialert(app.UIFigure, ME.message, 'Recognition Error');
                app.ResultLabel.Text = 'Recognition Failed';
                app.ResultLabel.FontColor = [0.8 0 0];
                app.updateStatus(['Error: ' ME.message]);
            end
        end

        function resetSystem(app)
            app.TrainDatabasePath = '';
            app.TestDatabasePath = '';
            app.OutputName = '';

            cla(app.TestAxes);
            cla(app.MatchAxes);
            title(app.TestAxes, 'Test Image');
            title(app.MatchAxes, 'Matched Image');

            app.ResultLabel.Text = 'System Reset';
            app.ResultLabel.FontColor = [0.2 0.2 0.2];
            app.StatusTextArea.Value = {'System reset completed.'};
        end

        function createComponents(app)

            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.Position = [180 100 1000 650];
            app.UIFigure.Name = 'PCA Face Recognition System';

            app.TitleLabel = uilabel(app.UIFigure);
            app.TitleLabel.Text = 'PCA-Based Face Recognition System';
            app.TitleLabel.FontSize = 26;
            app.TitleLabel.FontWeight = 'bold';
            app.TitleLabel.Position = [280 585 450 30];

            app.LeftPanel = uipanel(app.UIFigure);
            app.LeftPanel.Title = 'Control Panel';
            app.LeftPanel.Position = [20 130 220 420];

            app.LoadTrainDBButton = uibutton(app.LeftPanel, 'push');
            app.LoadTrainDBButton.Text = 'Load Training Database';
            app.LoadTrainDBButton.Position = [30 300 160 40];
            app.LoadTrainDBButton.ButtonPushedFcn = @(~,~) app.loadTrainDatabase();

            app.LoadTestDBButton = uibutton(app.LeftPanel, 'push');
            app.LoadTestDBButton.Text = 'Load Test Database';
            app.LoadTestDBButton.Position = [30 220 160 40];
            app.LoadTestDBButton.ButtonPushedFcn = @(~,~) app.loadTestDatabase();

            app.StartRecognitionButton = uibutton(app.LeftPanel, 'push');
            app.StartRecognitionButton.Text = 'Start Recognition';
            app.StartRecognitionButton.Position = [30 140 160 40];
            app.StartRecognitionButton.ButtonPushedFcn = @(~,~) app.startRecognition();

            app.ResetButton = uibutton(app.LeftPanel, 'push');
            app.ResetButton.Text = 'Reset';
            app.ResetButton.Position = [30 60 160 40];
            app.ResetButton.ButtonPushedFcn = @(~,~) app.resetSystem();

            app.RightPanel = uipanel(app.UIFigure);
            app.RightPanel.Title = 'Display Panel';
            app.RightPanel.Position = [260 130 700 400];

            app.TestAxes = uiaxes(app.RightPanel);
            app.TestAxes.Position = [50 80 250 250];
            title(app.TestAxes, 'Test Image');

            app.MatchAxes = uiaxes(app.RightPanel);
            app.MatchAxes.Position = [400 80 250 250];
            title(app.MatchAxes, 'Matched Image');

            app.ResultLabel = uilabel(app.UIFigure);
            app.ResultLabel.Text = 'System Ready';
            app.ResultLabel.FontSize = 18;
            app.ResultLabel.FontWeight = 'bold';
            app.ResultLabel.Position = [260 90 650 30];
            app.ResultLabel.FontColor = [0.2 0.2 0.2];

            app.StatusTextArea = uitextarea(app.UIFigure);
            app.StatusTextArea.Position = [20 20 940 60];
            app.StatusTextArea.Editable = 'off';
            app.StatusTextArea.Value = {'System initialized. Please load the training and test databases.'};

            app.UIFigure.Visible = 'on';
        end
    end

    methods (Access = public)

        function app = ResidentRecognitionApp
            createComponents(app)
            registerApp(app, app.UIFigure)

            if nargout == 0
                clear app
            end
        end

        function delete(app)
            delete(app.UIFigure)
        end
    end
end