function message(level, fmt, varargin)
    %ana.log.message        Log a message
    %
    %   FIXME
    %
    % For colored output, install the <a href="https://www.mathworks.com/matlabcentral/fileexchange/24093-cprintf-display-formatted-colored-text-in-command-window">cprintf</a> toolbox.
    %

    %TODO: 
    % - Contents.m file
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
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
