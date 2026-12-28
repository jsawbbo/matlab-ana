classdef testunit < matlab.unittest.TestCase
    %TESTUNIT   Compound unit syntax, formatting and symbolic arithmetic.
    methods(Test)
        function separators(tc)
            %SEPARATORS   Accept explicit operators and typographic whitespace.
            for sep = ["*","·","⋅","×"," ",string(char([9 32])), ...
                    string(char(160)),string(char(8201)),string(char(8239))]
                u = ana.units.unit("kg"+sep+"m/s^2");
                tc.verifyEqual(string(u,Style="ASCII"),"kg*m*s^-2");
            end
            u = ana.units.unit("  kg * m / s^2  ");
            tc.verifyEqual(string(u,Style="Unicode"),"kg·m·s⁻²");
            tc.verifyEqual(string(u,Style="HTML"),"kg·m·s<sup>-2</sup>");
        end

        function grouping(tc)
            %GROUPING   Distribute powers and respect left-associative division.
            cases = {
                "m/s*kg", "m*s^-1*kg"
                "m/s/kg", "m*s^-1*kg^-1"
                "m/(s*kg)", "m*s^-1*kg^-1"
                "m/(s/kg)", "m*s^-1*kg"
                "(m/s)^2", "m^2*s^-2"
                "(m/(s*kg))^(-2/3)", "m^(-2/3)*s^(2/3)*kg^(2/3)"
                "(m/s)²", "m^2*s^-2"
                "√(m/s)", "m^(1/2)*s^(-1/2)"
                "m*m/m", "m*m*m^-1"
                "ms", "ms"
                "dB", "dB"
            };
            for k = 1:size(cases,1)
                u = ana.units.unit(cases{k,1});
                tc.verifyEqual(string(u,Style="ASCII"),cases{k,2});
            end
        end

        function fractions(tc)
            %FRACTIONS   Group denominator terms without changing stored terms.
            u = ana.units.unit("m*s^-2*kg^-1");
            tc.verifyEqual(string(u,Style="ASCII",Fraction=true),"m/(s^2*kg)");
            tc.verifyEqual(string(u,Style="Unicode",Fraction=true),"m/(s²·kg)");
            tc.verifyEqual(string(u,Style="HTML",Fraction=true),"m/(s<sup>2</sup>·kg)");
            tc.verifyEqual(string(u,Style="ASCII"),"m*s^-2*kg^-1");
            v = ana.units.unit("s^-1");
            tc.verifyEqual(string(v,Style="ASCII",Fraction=true),"1/s");
            tc.verifyTrue(ana.units.unit("1/s") == v);
            w = ana.units.unit("m^(-2/3)");
            tc.verifyEqual(string(w,Style="ASCII",Fraction=true),"1/m^(2/3)");
            tc.verifyTrue(ana.units.unit(string(w,Style="ASCII",Fraction=true)) == w);
        end

        function invalid(tc)
            %INVALID   Do not accept a partial parse or dangling operator.
            for str = ["m*","m/","m//s","m**s","m/()","()","(m","m)", ...
                    "m(s)","(m)s","m^","m^(1/0)","m+kg","/m","m / "]
                [terms,len] = ana.units.unit.parse(str);
                tc.verifyEmpty(terms);
                tc.verifyEqual(len,0);
                tc.verifyError(@() ana.units.unit(str),"ANA:Units:InvalidSyntax");
            end
        end

        function emptyAndLength(tc)
            %EMPTYANDLENGTH   Distinguish an empty expression from invalid text.
            tc.verifyEqual(string(ana.units.unit()),"");
            tc.verifyEqual(string(ana.units.unit("")),"");
            tc.verifyEqual(string(ana.units.unit("   ")),"");
            tc.verifyEqual(string(ana.units.unit("1")),"1");
            [terms,len] = ana.units.unit.parse(' m/s ');
            tc.verifyNumElements(terms,2);
            tc.verifyEqual(len,5);
        end

        function prefixScale(tc)
            %PREFIXSCALE   Combine decimal and binary prefix powers only.
            import ana.units.unit
            cases = {
                "", 0
                "m", 0
                "kg", 3
                "um^2/ms", -9
                "mm^(1/2)", -1.5
                "km/mm", 6
                "KiB", 10*log10(2)
                "MiB/KiB", 10*log10(2)
                "KiB/kB", 10*log10(2)-3
                "KiB^(-1/2)", -5*log10(2)
                "N", 0
                "min", 0
                "dB", 0
            };
            for k = 1:size(cases,1)
                u = unit(cases{k,1});
                tc.verifyEqual(u.ScaleLog10,cases{k,2},'AbsTol',1e-14);
            end
        end

        function asPrefix(tc)
            %ASPREFIX   Return the target and source-to-target log multiplier.
            import ana.units.unit
            u = unit("mm");
            [other,scale] = u.as("m");
            tc.verifyTrue(other == unit.m);
            tc.verifyEqual(scale,-3);
            [other,scale] = unit.m.as(u);
            tc.verifyTrue(other == u);
            tc.verifyEqual(scale,3);
            [~,scale] = unit("mm^2").as("cm^2");
            tc.verifyEqual(scale,-2);
            [~,scale] = unit("KiB").as("kB");
            tc.verifyEqual(10^scale,1.024,'AbsTol',1e-14);
            [~,scale] = u.as(u);
            tc.verifyEqual(scale,0);
            tc.verifyError(@() u.as("s"),"ANA:Units:IncompatibleUnits");
        end

        function operators(tc)
            %OPERATORS   Check reduction, dimension and predefined units.
            import ana.units.unit
            u = unit.kg * unit.m / unit.s^2;
            tc.verifyEqual(string(u,Style="ASCII"),"kg*m*s^-2");
            tc.verifyTrue(u == unit("m*kg/s^2"));
            tc.verifyTrue(u.Dimension == unit("N").Dimension);
            tc.verifyTrue(unit("m*m") == unit("m^2"));
            tc.verifyTrue(unit("m/m") == unit());
            tc.verifyTrue(unit("m") ~= unit("cm"));
            tc.verifyTrue(unit("1") == unit());
            tc.verifyEqual(string(unit("m/s")^ana.type.rational(1,2),Style="ASCII"), ...
                "m^(1/2)*s^(-1/2)");
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
