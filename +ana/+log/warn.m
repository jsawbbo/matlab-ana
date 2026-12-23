function warn(fmt,varargin)
    %ana.log.warn       Log a warning message.
    %
    % Uses ANA logging rather than MATLAB's warning mechanism.
    % Formatting arguments follow sprintf syntax.
    % See also: ana.log.level, ana.log.message, ana.log.set
    
    ana.log.message('warn',fmt,varargin{:});
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
