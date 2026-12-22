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

    arguments
        level (1,1) ana.log.level
        fmt (1,1) string
    end
    arguments(Repeating)
        varargin
    end

    sess = session();

    %TODO: 
    % - add "%!" format (-> ana.util.exception2string)
    formattedMessage = sprintf(fmt, varargin{:});
    formattedMessage = sprintf('[%s] %s\n', pad(string(level),6), formattedMessage);

    % stdout (always on)
    if sess.LogLevel <= level
        try
            switch(level)
                case ana.log.level.ERROR
                    cprintf('*red','%s',formattedMessage);
                case ana.log.level.WARN
                    cprintf('*orange','%s',formattedMessage);
                case ana.log.level.NOTICE
                    cprintf('*Text','%s',formattedMessage);
                case ana.log.level.STATUS
                    cprintf('green','%s',formattedMessage);
                case ana.log.level.INFO
                    cprintf('Text','%s',formattedMessage);
                otherwise
                    fprintf('%s',formattedMessage);
            end
        catch
            fprintf('%s',formattedMessage);
        end
    end

    % loggers registered in the session
    N = numel(sess.LogInstances);
    bad = false(1,N);
    for k = 1:N
        try
            sess.LogInstances{k}.write(level, formattedMessage);
        catch
            bad(k) = true;
        end
    end

    % remove faulty loggers
    if any(bad)
        sess.Logger = sess.Logger(~bad);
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
