function error(fmt,varargin)
    %ana.log.error      Log an error message without throwing an exception.
    %
    % Formatting arguments follow sprintf syntax.
    % See also: ana.log.level, ana.log.message, ana.log.set
    
    ana.log.message('error',fmt,varargin{:});
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
