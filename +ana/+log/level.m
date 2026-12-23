classdef level < int32
    %ana.log.level      Ordered logging severity levels.
    %
    % Levels range from TRACE (-2) to ERROR (4). A message is emitted
    % when its level is greater than or equal to the configured threshold.
    % See also: ana.log.set, ana.log.message
    enumeration
        ERROR   (4)    % Things that are definitely wrong
        WARN    (3)    % Things that might be wrong
        NOTICE  (2)    % Things that are noteworthy.
        STATUS  (1)    % Status message.
        INFO    (0)    % Informational message.
        DEBUG   (-1)   % Detailed information for debugging
        TRACE   (-2)   % Extremely detailed flow tracing
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
