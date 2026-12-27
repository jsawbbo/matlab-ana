classdef testisnonascii < matlab.unittest.TestCase
    %TESTISNONASCII   Classification of ASCII and non-ASCII code units.

    methods(Test)
        function boundary(tc)
            %BOUNDARY   Include ASCII control characters and DEL.
            tc.verifyEqual(ana.unicode.isnonascii(char([0 32 65 127 128 255])), ...
                [false false false false true true]);
        end

        function text(tc)
            %TEXT   Return a code-unit mask for both text representations.
            tc.verifyEqual(ana.unicode.isnonascii("aµm"),[false true false]);
            tc.verifyEqual(ana.unicode.isnonascii('aµm'),[false true false]);
            tc.verifyEqual(ana.unicode.isnonascii(['aµ'; 'Ωb']), ...
                [false true; true false]);
            tc.verifyEmpty(ana.unicode.isnonascii(""));
            tc.verifyEmpty(ana.unicode.isnonascii(''));
        end

        function supplementary(tc)
            %SUPPLEMENTARY   Both code units of a surrogate pair are non-ASCII.
            str = char([55349 57099]);
            tc.verifyEqual(ana.unicode.isnonascii(str),[true true]);
        end

        function invalid(tc)
            %INVALID   Do not silently pad string arrays or convert numbers.
            id = "ANA:Unicode:InvalidArgument";
            tc.verifyError(@() ana.unicode.isnonascii(["a","µ"]),id);
            tc.verifyError(@() ana.unicode.isnonascii(string(missing)),id);
            tc.verifyError(@() ana.unicode.isnonascii(128),id);
        end
    end
end

% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
