function res = isnonascii(str)
    %ana.unicode.isnonascii   Identify non-ASCII UTF-16 code units.
    %
    %   RES = ana.unicode.isnonascii(STR) returns a logical mask for
    %   a character array or scalar, nonmissing string. Character array
    %   dimensions are preserved; strings are converted to character rows.
    %   ASCII includes all code values from 0 to 127, including controls.
    %   A supplementary Unicode character occupies two UTF-16 code units;
    %   both positions are marked true. This is not a Unicode validity check.
    %
    %   Example:
    %       ana.unicode.isnonascii("aµm")  % [false true false]
    %
    %   See also isstrprop, char.

    if isstring(str) && isscalar(str) && ~ismissing(str)
        str = char(str);
    elseif ~ischar(str)
        error("ANA:Unicode:InvalidArgument", ...
            "Expected a character array or a nonmissing scalar string.")
    end

    res = str > char(127);
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
