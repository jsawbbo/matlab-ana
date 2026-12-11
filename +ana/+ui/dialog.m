function res = dialog(message, title, opts)
    %ana.ui.dialog      "Optional" dialog.
    %
    %
    %
    %
    %
    arguments
        message string                      % Dialog message.
        title string                        % Dialog title.
        opts.Type char = 'info'             % Dialog type ('info','question','help','warning','error').
        opts.Buttons cell = {}              % Button definition {'<label>', function}, ...}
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
    row = [];
    if ~isempty(opts.ID)
        dialogs = ana.session().Config.ana.dialogs;
        row = dialogs.disabled.select("id", opts.ID);

        if isempty(row)
            row = numel(dialogs.disabled) + 1;
        else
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
    disabled = app.Disabled;

    % save result (if applicable)
    if ~isempty(dialogs) && disabled
        entry = struct(id=opts.ID,...
            result=res, ...
            title=title,...
            message=message);

        dialogs.disabled.set(row, entry);
        dialogs.save();
    end
end
