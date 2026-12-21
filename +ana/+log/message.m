function message(level, fmt, varargin)
    %ana.log.message        Log a formatted message at a specified level.
    %
    % Syntax:
    %   ana.log.message(level, fmt, ...)
    %
    % Level is converted to ana.log.level. Messages below the session's
    % LogLevel threshold are suppressed. If the threshold cannot be read,
    % the message is emitted regardless of level.
    %
    % Arguments following fmt are passed to sprintf. Output is prefixed
    % with the level name and terminated by a newline. Messages are
    % written to the command window and, when configured, the session's
    % log file. File output errors are caught without reporting them.
    %
    % Colored command-window output uses the optional cprintf toolbox;
    % plain fprintf output is used when colored output fails.
    %
    % See also: ana.log.level, ana.log.set

    %TODO: 
    % - see VidRe: allow log message be temporarily capture to a string
    %   (esp. useful for GUIs)
    % - add "%!" format (-> ana.util.exception2string)
    level = ana.log.level(level);

    try
        if ana.session().LogLevel > level
            return
        end
    catch
    end

    formattedMessage = sprintf(fmt, varargin{:});
    formattedMessage = sprintf('[%s] %s\n', pad(string(level),6), formattedMessage);

    try
        switch(level)
            case ana.log.level.ERROR
                cprintf('*red',formattedMessage);
            case ana.log.level.WARN
                cprintf('*orange',formattedMessage);
            case ana.log.level.NOTICE
                cprintf('*Text',formattedMessage);
            case ana.log.level.STATUS
                cprintf('green',formattedMessage);
            case ana.log.level.INFO
                cprintf('Text',formattedMessage);
            otherwise
                fprintf(formattedMessage);
        end
    catch
        fprintf(formattedMessage);
    end

    try
        fd = ana.session().LogFile;
        if ~isempty(fd)
                fprintf(fd, formattedMessage);
        end
    catch
    end
end

function res = exception2string(e)
    arguments
        e (1,1) 
    end
    
    res = string(e.message);
    res = res + newline + "[" + string(e.identifier) + "]";
    
    if isempty(e.stack)
        return
    end
    
    % get location from stack
    file = e.stack(1).file;
    name = e.stack(1).name;
    line = e.stack(1).line;
    
    try
        % toolbox
        toolboxdirs = split(path(), pathsep);
        match = cellfun(@(item) startsWith(file,[item filesep]), toolboxdirs);
        toolboxdirs = toolboxdirs(match);
    
        toolbox = [];
        if ~isempty(toolboxdirs)
            [~, idx] = max(strlength(toolboxdirs));
    
            toolbox = ana.fs.path(toolboxdirs{idx});
        end
    
        % file in toolbox
        if ~isempty(toolbox)
            file = ana.fs.path(file);
            file = file(numel(toolbox)+1:end);
            file = string(file);
        end
    catch
        toolbox = [];
    end
    
    % output
    res = res + newline + "in";
    res = res + newline + "   function: " + string(name);
    
    if ~isempty(toolbox)
        res = res + newline + "       path: " + string(toolbox);
    end
    
    res = res + newline + "       file: " + string(file);
    res = res + newline + "       line: " + string(line);
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
