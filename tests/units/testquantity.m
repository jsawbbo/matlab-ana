classdef testquantity < matlab.unittest.TestCase
    %TESTQUANTITY   Quantity storage, text round trips and conversion.
    methods(Test)
        function storage(tc)
            %STORAGE   Preserve values, shape and the supplied unit.
            import ana.units.quantity
            import ana.units.unit
            q = quantity(reshape(1:24,[2 3 4]),"B");
            tc.verifyEqual(q.Value,reshape(1:24,[2 3 4]));
            tc.verifyTrue(q.Unit == unit("B"));
            tc.verifyEqual(quantity().Value,[]);
            tc.verifyEqual(quantity(1024,"B").Value,1024);
        end

        function parsing(tc)
            %PARSING   Accept scalar and rectangular numeric text.
            import ana.units.quantity
            cases = {
                "1.5cm", 1.5, "cm"
                "[0.1 1.0 2.0] cm", [0.1 1 2], "cm"
                "[0.1; 1.0; 2.0] cm", [0.1;1;2], "cm"
                "[1, 2; 3 4] mm", [1 2;3 4], "mm"
                "[-1e-3 +2E3 .5] V", [-1e-3 2e3 .5], "V"
                "[NaN Inf -Inf]", [NaN Inf -Inf], ""
                "[] m", [], "m"
                "3", 3, ""
            };
            for k = 1:size(cases,1)
                q = quantity(cases{k,1});
                tc.verifyTrue(isequaln(q.Value,cases{k,2}));
                tc.verifyEqual(string(q.Unit,Style="ASCII"),cases{k,3});
            end
        end

        function formatting(tc)
            %FORMATTING   Preserve array shape and double precision in text.
            import ana.units.quantity
            q = quantity([1 2;3 4],"mm");
            tc.verifyEqual(string(q,Style="ASCII"),"[1 2; 3 4] mm");
            tc.verifyEqual(string(q,Style="Unicode"), ...
                "[1 2; 3 4]" + string(char(8239)) + "mm");
            for value = {pi,[pi eps realmin realmax],[1;2],[],[NaN Inf -Inf]}
                q = quantity(value{1},"m/s");
                for style = ["ASCII","Unicode"]
                    r = quantity(string(q,Style=style));
                    tc.verifyTrue(isequaln(r.Value,q.Value));
                    tc.verifyTrue(r.Unit == q.Unit);
                end
            end
        end

        function invalid(tc)
            %INVALID   Reject malformed arrays and executable expressions.
            import ana.units.quantity
            for str = ["","[1 2","[1;2 3]","[1,,2]","[1;]", ...
                    "[1+2] m","[1:3] m","[sin(1)] m","[1 2] bogus"]
                tc.verifyError(@() quantity(str),"ANA:Units:InvalidSyntax");
            end
        end

        function conversion(tc)
            %CONVERSION   Apply a common scale without changing the source.
            import ana.units.quantity
            import ana.units.unit
            q = quantity([1 2;3 4],"cm");
            r = q.as(unit.m);
            tc.verifyEqual(r.Value,[1 2;3 4]*0.01,'RelTol',1e-14);
            tc.verifyTrue(r.Unit == unit.m);
            tc.verifyEqual(q.Value,[1 2;3 4]);
            r = quantity(1000,"KiB").as("kB");
            tc.verifyEqual(r.Value,1024,'RelTol',1e-14);
            tc.verifyError(@() q.as("s"),"ANA:Units:IncompatibleUnits");
            tc.verifyError(@() quantity(1,"Cel").as("K"),"ANA:Units:IncompatibleUnit");
            tc.verifyError(@() quantity(1,"dB").as("1"),"ANA:Units:IncompatibleUnit");
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
