function bootstrap()
    %ana.bootstrap     Discover and prepare ANA's runtime environment.
    %
    % This function is used internally (but can also be used manually) for scanning
    % the environment of ANA (such as, for example, detecting schemes).
    %
    persistent initialized

    if isempty(initialized)
        tic();

        ana.config.scheme.scan();

        initialized = true;
        t = toc();
        if t > ana.default.BootstrapLimit
            warning("ANA:AuthorWarning:Duration", "Bootstrap took longer then expected.");
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
