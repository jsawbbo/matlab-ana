classdef testparen2double < matlab.unittest.TestCase
    %TESTPAREN2DOUBLE Test conversion of parenthesized numeric text.
    methods (Test)
        function scalars(tc)
            % Accept plain and parenthesized scalar text.
            tc.verifyEqual(ana.string.paren2double(" -2.5e2 "),-250);
            tc.verifyEqual(ana.string.paren2double('(+.5)'),0.5);
        end

        function arrays(tc)
            % Preserve rows, columns and individual special values.
            tc.verifyEqual(ana.string.paren2double(" (1, 2; 3 4) "),[1 2; 3 4]);
            tc.verifyEqual(ana.string.paren2double("(1E-2; -Inf; NaN)"),[0.01; -Inf; NaN]);
            tc.verifyEqual(ana.string.paren2double("( )"),[]);
        end

        function validity(tc)
            % Distinguish valid NaN and empty arrays from invalid text.
            for s = ["NaN","(NaN)","(1 NaN)","()"]
                [~,valid] = ana.string.paren2double(s);
                tc.verifyTrue(valid);
            end
            [value,valid] = ana.string.paren2double("(1;bad)");
            tc.verifyEqual(value,NaN);
            tc.verifyFalse(valid);
        end

        function invalidText(tc)
            % Reject the whole input when any row is invalid.
            for s = ["", missing, "[1 2]", "1 2", "(1", "2)", "(1,,2)", ...
                    "(1;)", "(1 2;3)", "(1;bad)", "(1+2)", "(1) extra"]
                tc.verifyEqual(ana.string.paren2double(s),NaN);
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
