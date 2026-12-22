function message(level, fmt, varargin)
    %ana.log.message        Log a formatted message at a specified level.
    %
    % Syntax:
    %   ana.log.message(level, fmt, ...)
    %
    % Level is converted to ana.log.level. The command window and each
    % registered logging instance have independent severity thresholds.
    % If session initialization fails, console logging remains available
    % at the DEBUG threshold.
    %
    % Arguments following fmt are passed to ana.string.sprintf (%! for exceptions). Output is prefixed
    % with the level name and terminated by a newline. Additional output
    % is delivered through registered ana.io.writer instances. Failing
    % instances are automatically unregistered.
    %
    % Colored command-window output uses the optional cprintf toolbox;
    % plain fprintf output is used when colored output fails.
    %
    % See also: ana.log.level, ana.log.instance

    arguments
        level (1,1) ana.log.level
        fmt (1,1) string
    end
    arguments(Repeating)
        varargin
    end

    sess = session();

    formattedMessage = ana.string.sprintf(fmt, varargin{:});
    formattedMessage = sprintf('[%s] %s\n', pad(string(level),6), formattedMessage);

    % command window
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
        sess.LogInstances = sess.LogInstances(~bad);
    end
end


% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
