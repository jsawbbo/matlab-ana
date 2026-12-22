function res = dialog(message, title, opts)
    %ana.ui.dialog      Display an optional dialog and return the response.
    %
    % Syntax:
    %   res = ana.ui.dialog(message,title)
    %   res = ana.ui.dialog(message,title,Name=Value,...)
    %
    %   Displays a dialog with a message, heading, icon and up to three
    %   buttons. The function waits for the user's response and returns
    %   the selected button label in lower case as a scalar string.
    %
    % Options:
    %   Type        Dialog type: 'info' (default), 'question', 'help',
    %               'warning' or 'error'. Determines the default icon
    %               and buttons. A question offers Ok and Cancel;
    %               the other types offer Ok only.
    %   Buttons     Cell array of up to three button definitions, each
    %               of the form {label,key}. The key is 'default' for
    %               Return, 'escape' for Escape, or '' for neither.
    %               Buttons are arranged in the supplied order from
    %               left to right. An empty array uses the defaults.
    %   ID          Unique dialog identifier. If supplied, allows the
    %               user to suppress subsequent invocations of the dialog.
    %   Program     Optional program name, prefixed to the window title.
    %   Icon        Custom image source for the dialog icon. If empty,
    %               the icon is selected according to Type.
    %   Width       Initial window width in pixels (default: 500).
    %   Height      Initial window height in pixels (default: 200).
    %   Parent      Reference window for positioning. Defaults to groot
    %               (screen-centered modal dialog). A figure centers
    %               the modal dialog relative to that figure. Use []
    %               for a nonmodal dialog; the function still waits.
    %   Position    Initial lower-left window position [x,y] in pixels.
    %               Overrides automatic positioning when supplied.
    %
    %   Pressing Return or Escape activates the respective assigned
    %   button, if defined. A window-close request returns "cancel"
    %   without remembering the response if an escape button is defined;
    %   otherwise the close request is ignored.
    %
    %   If ID is supplied, the dialog offers a "Never show this dialog
    %   again" checkbox. When selected, the response, title and message
    %   are stored in the /ana/dialogs configuration (except for a cancel
    %   response). Subsequent calls
    %   with the same ID return the stored response without displaying
    %   a dialog. Use a distinct ID when the meaning of a dialog changes.
    %   Remove the corresponding entry from the disabled table to
    %   re-enable a dialog.
    %
    % Examples:
    %   ana.ui.dialog("Operation completed.","Information", ...
    %       ID="MyProgram:Completed");
    %
    %   res = ana.ui.dialog("Continue?","Confirmation", ...
    %       Type="question", ...
    %       Buttons={{'Yes','default'},{'No',''},{'Cancel','escape'}});
    %
    % See also: ana.ui.icon, ana.config.file, ana.config.node.table

    %TODO: The app should use grid layout (e.g. to reclaim space of the NeverCheckBox).
    arguments
        message string                      % Dialog message.
        title string                        % Dialog title.
        opts.Type char = 'info'             % Dialog type ('info','question','help','warning','error').
        opts.Buttons cell = {}              % Button definitions {label,key}.
        opts.Width {mustBeNumeric} = 500    % Width and
        opts.Height {mustBeNumeric} = 200   % height of the dialog window in pixels.
        opts.Program char = []              % The program name.
        opts.ID char = []                   % Dialog ID (for dialog settings).
        opts.Icon = []                      % Dialog icon.
        opts.Parent = groot                 % Parent window.
        opts.Position = []                  % Dialog position.
    end

    % if ID is given, check if disabled
    dialogs = [];
    if ~isempty(opts.ID)
        dialogs = ana.session().Config.ana.dialogs;
        row = dialogs.disabled.select("id", opts.ID);

        if ~isempty(row)
            assert(isscalar(row));
            data = dialogs.disabled(row);

            res = data.result.get();
            return
        end
    end

    % run dialog
    app = ana.ui.dialogapp(message,title, ...
        Type=opts.Type,Buttons=opts.Buttons,Icon=opts.Icon,...
        Width=opts.Width,Height=opts.Height,...
        Parent=opts.Parent,Position=opts.Position,...
        Program=opts.Program,ID=opts.ID);
    cleanup = onCleanup(@() delete(app));

    uiwait(app.UIFigure);

    res = app.Result;
    disabled = app.Disabled && ~(res == "cancel");

    % save result (if applicable)
    if ~isempty(dialogs) && disabled
        row = dialogs.disabled.select("id", opts.ID);
        if isempty(row)
            row = numel(dialogs.disabled) + 1;
        end

        entry = struct(id=opts.ID,...
            result=res, ...
            title=title,...
            message=message);

        dialogs.disabled.set(row, entry);
        dialogs.save();
    end
end
