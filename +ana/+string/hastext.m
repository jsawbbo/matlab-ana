function res = hastext(s)
    %ANA.STRING.HASTEXT True if any element contains at least one character.
    %
    %   Returns a scalar logical for a string array of any size. Empty
    %   arrays return false. Empty and missing strings contribute no text.
    %   Whitespace counts as text. Character vectors convert to strings.
    arguments
        s string
    end

    res = any(strlength(s) > 0, 'all');
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
