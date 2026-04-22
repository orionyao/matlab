classdef BurglarAlarmClient < matlab.apps.AppBase

    % UI Components
    properties (Access = public)
        UIFigure                matlab.ui.Figure
        
        PINLabel                matlab.ui.control.Label
        PINEditField            matlab.ui.control.EditField
        SubmitButton            matlab.ui.control.Button
        ClearButton             matlab.ui.control.Button
        
        MaskedPINLabel          matlab.ui.control.Label
        StatusLabel             matlab.ui.control.Label
        
        AccessibilityTitleLabel matlab.ui.control.Label
        FontSizeLabel           matlab.ui.control.Label
        FontColorLabel          matlab.ui.control.Label
        BackgroundLabel         matlab.ui.control.Label
        
        FontSizeSlider          matlab.ui.control.Slider
        FontColorDropDown       matlab.ui.control.DropDown
        BackgroundDropDown      matlab.ui.control.DropDown
    end

    % Internal data
    properties (Access = private)
        RealPIN char = ''
    end

    methods (Access = private)

        function createComponents(app)
            % Main window
            app.UIFigure = uifigure('Name', 'Burglar Alarm Client - Yiming');
            app.UIFigure.Position = [100 100 560 420];
            app.UIFigure.Color = [0.94 0.94 0.94];

            % PIN label
            app.PINLabel = uilabel(app.UIFigure);
            app.PINLabel.Position = [40 355 100 22];
            app.PINLabel.Text = 'Enter PIN:';
            app.PINLabel.FontSize = 12;

            % PIN edit field
            app.PINEditField = uieditfield(app.UIFigure, 'text');
            app.PINEditField.Position = [130 355 180 22];
            app.PINEditField.FontSize = 12;
            app.PINEditField.Placeholder = 'Type PIN here';

            % Submit button
            app.SubmitButton = uibutton(app.UIFigure, 'push');
            app.SubmitButton.Position = [330 355 80 22];
            app.SubmitButton.Text = 'Submit';
            app.SubmitButton.ButtonPushedFcn = @(src, event) submitPIN(app);

            % Clear button
            app.ClearButton = uibutton(app.UIFigure, 'push');
            app.ClearButton.Position = [425 355 80 22];
            app.ClearButton.Text = 'Clear';
            app.ClearButton.ButtonPushedFcn = @(src, event) clearPIN(app);

            % Masked PIN display
            app.MaskedPINLabel = uilabel(app.UIFigure);
            app.MaskedPINLabel.Position = [40 315 300 22];
            app.MaskedPINLabel.Text = 'Masked PIN: ';
            app.MaskedPINLabel.FontSize = 12;
            app.MaskedPINLabel.FontColor = [0 0 0];

            % Status label
            app.StatusLabel = uilabel(app.UIFigure);
            app.StatusLabel.Position = [40 280 460 22];
            app.StatusLabel.Text = 'Status: Waiting for PIN input';
            app.StatusLabel.FontSize = 11;
            app.StatusLabel.FontColor = [0 0.5 0];

            % Accessibility title
            app.AccessibilityTitleLabel = uilabel(app.UIFigure);
            app.AccessibilityTitleLabel.Position = [40 220 220 22];
            app.AccessibilityTitleLabel.Text = 'Accessibility Settings';
            app.AccessibilityTitleLabel.FontSize = 13;
            app.AccessibilityTitleLabel.FontWeight = 'bold';

            % Font size label
            app.FontSizeLabel = uilabel(app.UIFigure);
            app.FontSizeLabel.Position = [40 180 100 22];
            app.FontSizeLabel.Text = 'Font Size:';
            app.FontSizeLabel.FontSize = 12;

            % Font size slider
            app.FontSizeSlider = uislider(app.UIFigure);
            app.FontSizeSlider.Position = [140 190 240 3];
            app.FontSizeSlider.Limits = [10 20];
            app.FontSizeSlider.Value = 12;
            app.FontSizeSlider.ValueChangedFcn = @(src, event) updateStyle(app);

            % Font color label
            app.FontColorLabel = uilabel(app.UIFigure);
            app.FontColorLabel.Position = [40 140 100 22];
            app.FontColorLabel.Text = 'Font Color:';
            app.FontColorLabel.FontSize = 12;

            % Font color dropdown
            app.FontColorDropDown = uidropdown(app.UIFigure);
            app.FontColorDropDown.Position = [140 140 150 22];
            app.FontColorDropDown.Items = {'Black','Blue','Red','Green'};
            app.FontColorDropDown.Value = 'Black';
            app.FontColorDropDown.ValueChangedFcn = @(src, event) updateStyle(app);

            % Background label
            app.BackgroundLabel = uilabel(app.UIFigure);
            app.BackgroundLabel.Position = [40 100 100 22];
            app.BackgroundLabel.Text = 'Background:';
            app.BackgroundLabel.FontSize = 12;

            % Background dropdown
            app.BackgroundDropDown = uidropdown(app.UIFigure);
            app.BackgroundDropDown.Position = [140 100 150 22];
            app.BackgroundDropDown.Items = {'Light Gray','White','Light Blue','Light Green'};
            app.BackgroundDropDown.Value = 'Light Gray';
            app.BackgroundDropDown.ValueChangedFcn = @(src, event) updateStyle(app);
        end

        function submitPIN(app)
            enteredPIN = app.PINEditField.Value;

            if isempty(enteredPIN)
                app.StatusLabel.Text = 'Status: No PIN entered';
                app.StatusLabel.FontColor = [1 0 0];
                return;
            end

            % Store real PIN internally
            app.RealPIN = enteredPIN;

            % Show obfuscated PIN separately
            app.MaskedPINLabel.Text = ['Masked PIN: ' repmat('*', 1, strlength(enteredPIN))];

            % Clear input field so real PIN is not left visible
            app.PINEditField.Value = '';

            % Update status without exposing the PIN
            app.StatusLabel.Text = 'Status: PIN captured successfully';
            app.StatusLabel.FontColor = [0 0.5 0];

            % Future integration point:
            % send PIN to controller /
        end
        function clearPIN(app)
            app.RealPIN = '';
            app.PINEditField.Value = '';
            app.MaskedPINLabel.Text = 'Masked PIN: ';
            app.StatusLabel.Text = 'Status: PIN cleared';
            app.StatusLabel.FontColor = [0.85 0.33 0.10];
        end

        function updateStyle(app)
            fs = round(app.FontSizeSlider.Value);
            fontColor = app.getFontColor(app.FontColorDropDown.Value);
            bgColor = app.getBackgroundColor(app.BackgroundDropDown.Value);

            % Apply font sizes
            app.PINLabel.FontSize = fs;
            app.PINEditField.FontSize = fs;
            app.SubmitButton.FontSize = fs;
            app.ClearButton.FontSize = fs;
            app.MaskedPINLabel.FontSize = fs;
            app.StatusLabel.FontSize = max(fs - 1, 10);

            app.AccessibilityTitleLabel.FontSize = fs + 1;
            app.FontSizeLabel.FontSize = fs;
            app.FontColorLabel.FontSize = fs;
            app.BackgroundLabel.FontSize = fs;
            app.FontColorDropDown.FontSize = fs;
            app.BackgroundDropDown.FontSize = fs;

            % Apply font colors
            app.PINLabel.FontColor = fontColor;
            app.MaskedPINLabel.FontColor = fontColor;
            app.AccessibilityTitleLabel.FontColor = fontColor;
            app.FontSizeLabel.FontColor = fontColor;
            app.FontColorLabel.FontColor = fontColor;
            app.BackgroundLabel.FontColor = fontColor;

            % Keep status label special if it already indicates state
            % but you can also force it to fontColor if you prefer

            % Apply background color
            app.UIFigure.Color = bgColor;
        end

        function c = getFontColor(~, name)
            switch name
                case 'Black'
                    c = [0 0 0];
                case 'Blue'
                    c = [0 0 1];
                case 'Red'
                    c = [1 0 0];
                case 'Green'
                    c = [0 0.5 0];
                otherwise
                    c = [0 0 0];
            end
        end

        function c = getBackgroundColor(~, name)
            switch name
                case 'Light Gray'
                    c = [0.94 0.94 0.94];
                case 'White'
                    c = [1 1 1];
                case 'Light Blue'
                    c = [0.90 0.95 1.00];
                case 'Light Green'
                    c = [0.90 1.00 0.90];
                otherwise
                    c = [0.94 0.94 0.94];
            end
        end
    end

    methods (Access = public)

        function app = BurglarAlarmClient
            createComponents(app);
        end

        function delete(app)
            if isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end
    end
end