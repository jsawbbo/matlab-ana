function trace(fmt,varargin)
    %ana.log.trace      Log a trace message with caller stack information.
    %
    % Formatting arguments follow sprintf syntax. The trace includes
    % file, function and line information from dbstack.
    % Note: the threshold check currently references obsolete log state.
    % See also: ana.log.level, ana.log.message, ana.log.set

    if ana.log.g.level > ana.log.level.TRACE
        return
    end

    % user message
    msg = string(sprintf(fmt,varargin{:}));

    % debug trace
    st = dbstack(1);
    for i = 1:length(st)
        msg = msg + ...
            sprintf("\n\n    %-3d file: %s\n        name: %s\n        line: %d", ...
                i, ...
                st(i).file, st(i).name, st(i).line);
    end

    ana.log.message('trace',msg);
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
