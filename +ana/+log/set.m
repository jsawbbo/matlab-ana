function set(options)
    %ana.log.set         Configure session logging.
    %
    % Syntax:
    %   ana.log.set(Level="info")
    %   ana.log.set(File="session.log", Mode="a")
    %   ana.log.set(File=false)
    %
    % Level sets the minimum severity to emit (see ana.log.level).
    % File accepts a filename as text to open a log file, or a nonempty
    % nontext value to close the current file. Empty options leave the
    % corresponding setting unchanged.
    % Mode is passed to fopen (default "w", overwrite; "a", append).
    %
    % Settings are stored in ana.session. Command-window output remains
    % enabled when file logging is configured.
    %
    % See also: ana.log.message, ana.log.level
    arguments 
        options.File = []               % The file name.
        options.Mode string = "w"       % File open mode.
        options.Level = []              % Log-level threshold.
    end

    s = ana.session;

    % log level
    if ~isempty(options.Level)
        s.LogLevel = ana.log.level(options.Level);
    end

    % log file
    if ~isempty(options.File)
        filename = options.File;

        if isstring(filename) || ischar(filename)
            % open log file
            s.LogFile = fopen(filename,options.Mode);
        else
            % close file
            try 
                fclose(s.LogFile);
            catch
            end
            s.LogFile = [];
        end
    end
end