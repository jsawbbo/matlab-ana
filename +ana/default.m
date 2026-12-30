classdef default
    %ana.default        ANA built-in defaults.
    %

    %% PUBLIC
    properties (Constant)
        Indentation = 4             % Structured file indentation (such as for YAML).
        YAMLStyle = "block"         % YAML output style ("flow", "block" or "auto").
        Unicode = true              % Use UNICODE features (such as with units).
        UnitStyle = "ASCIII"        % Default style for serialization of units ("Unicode" or "ASCII").
    end

    %% INTERNAL
    properties (Constant,Hidden)
        BootstrapLimit = 2
        Blocksize = 4096
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
