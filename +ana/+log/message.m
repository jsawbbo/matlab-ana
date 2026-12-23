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

    message = ana.string.sprintf(fmt, varargin{:});
    message = sprintf("[%s] %s\n", pad(string(level),6), message);

    lines = strsplit(message,"\n");

    % command window
    if sess.LogLevel <= level
        for k = 1:numel(lines)
            message = lines(k);
            if k > 1
                message = "         " + message;
            end

            try
                switch(level)
                    case ana.log.level.ERROR
                        cprintf('*red',"%s\n",message);
                    case ana.log.level.WARN
                        cprintf('*orange',"%s\n",message);
                    case ana.log.level.NOTICE
                        cprintf('*Text',"%s\n",message);
                    case ana.log.level.STATUS
                        cprintf('green',"%s\n",message);
                    case ana.log.level.INFO
                        cprintf('Text',"%s\n",message);
                    otherwise
                        fprintf("%s\n",message);
                end
            catch
                fprintf("%s\n",message);
            end
        end
    end

    % loggers registered in the session
    N = numel(sess.LogInstances);
    bad = false(1,N);
    for k = 1:N
        try
            sess.LogInstances{k}.write(level, lines(1) + newline);
            sess.LogInstances{k}.Writer.indent(+1);

            for j = 2:numel(lines)
                sess.LogInstances{k}.write(level, " " + lines(j) + newline);
            end

            sess.LogInstances{k}.Writer.indent(-1);
        catch
            bad(k) = true;
        end
    end

    % remove faulty loggers
    if any(bad)
        sess.LogInstances = sess.LogInstances(~bad);
    end
end


% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
