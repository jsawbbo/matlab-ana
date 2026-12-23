classdef testhastext < matlab.unittest.TestCase
    %TESTHASTEXT Test text presence after conversion to strings.

    methods (Test)
        function scalarText(testCase)
            % Empty text is absent, while whitespace counts as text.
            testCase.verifyFalse(ana.string.hastext(""));
            testCase.verifyFalse(ana.string.hastext(''));
            testCase.verifyTrue(ana.string.hastext('abc'));
            testCase.verifyTrue(ana.string.hastext(" "));
            testCase.verifyTrue(ana.string.hastext(newline));
        end

        function emptyArrays(testCase)
            % Empty arrays have no text regardless of shape.
            testCase.verifyFalse(ana.string.hastext([]));
            testCase.verifyFalse(ana.string.hastext(strings(0, 3)));
            testCase.verifyFalse(ana.string.hastext(strings(2, 0)));
        end

        function missingStrings(testCase)
            % Missing elements neither supply text nor mask other text.
            absent = string(missing);
            testCase.verifyFalse(ana.string.hastext(absent));
            testCase.verifyFalse(ana.string.hastext(["", absent]));
            testCase.verifyTrue(ana.string.hastext([absent, "abc"]));
        end

        function multidimensionalArray(testCase)
            % Reduce all dimensions to one logical value.
            s = strings(2, 3, 4);
            testCase.verifyEqual(ana.string.hastext(s), false);
            s(2, 3, 4) = "x";
            testCase.verifyEqual(ana.string.hastext(s), true);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
