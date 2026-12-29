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

        function scaleLog10(tc)
            %SCALELOG10   Combine prefix powers and intrinsic governor scales.
            import ana.units.unit
            cases = {
                "", 0
                "m", 0
                "kg", 3
                "um^2/ms", -9
                "mm^(1/2)", -1.5
                "km/mm", 6
                "b", 0
                "B", log10(8)
                "kB", log10(8000)
                "KiB", log10(8192)
                "MiB/KiB", 10*log10(2)
                "KiB/kB", 10*log10(2)-3
                "KiB^(-1/2)", -0.5*log10(8192)
                "N", 3
                "N^2", 6
                "mN", 0
                "min", log10(60)
                "min^-1", -log10(60)
            };
            for k = 1:size(cases,1)
                u = unit(cases{k,1});
                tc.verifyEqual(u.ScaleLog10,cases{k,2},'AbsTol',1e-14);
            end
        end

        function asScale(tc)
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
            [~,scale] = unit("B").as("b");
            tc.verifyEqual(10^scale,8,'AbsTol',1e-14);
            [~,scale] = unit("KiB").as("b");
            tc.verifyEqual(10^scale,8192,'RelTol',1e-14);
            [~,scale] = unit("min").as("s");
            tc.verifyEqual(10^scale,60,'RelTol',1e-14);
            [~,scale] = unit("N").as("kg*m/s^2");
            tc.verifyEqual(scale,0,'AbsTol',1e-14);
            [~,scale] = u.as(u);
            tc.verifyEqual(scale,0);
            tc.verifyError(@() u.as("s"),"ANA:Units:IncompatibleUnits");
        end

        function basis(tc)
            %BASIS   Express dimensions in the unscaled ANA basis.
            import ana.units.unit
            cases = {
                "N", "m*s^-2*g"
                "kg", "g"
                "°C", "K"
                "V", "m^2*s^-2*g*C^-1"
                "sr", "rad^2"
                "V/√Hz", "m^2*s^(-3/2)*g*C^-1"
                "B", ""
                "dB", ""
                "", ""
            };
            for k = 1:size(cases,1)
                u = unit(cases{k,1});
                b = u.basis();
                tc.verifyEqual(string(b,Style="ASCII"),cases{k,2});
                tc.verifyTrue(unit.compatible(u,b));
                tc.verifyTrue(b.iscompatible());
                tc.verifyEqual(b.ScaleLog10,0);
            end
            [~,scale,offset] = unit("N").as(unit("N").basis());
            tc.verifyEqual(scale,3);
            tc.verifyEqual(offset,0);
        end

        function conversionCompatibility(tc)
            %CONVERSIONCOMPATIBILITY   Distinguish dimensions and computability.
            import ana.units.unit
            for str = ["","1","m/s","KiB","K^2","°C","°F","m°C","Cel"]
                u = unit(str);
                tc.verifyTrue(u.iscompatible());
            end
            for str = ["dB","Np","°C/s","°C^2","°C*°F","°C^-1"]
                u = unit(str);
                tc.verifyFalse(u.iscompatible());
            end
            tc.verifyTrue(unit.compatible(unit("°C/s"),unit("K/s")));
            tc.verifyError(@() unit("°C/s").as("K/s"),"ANA:Units:IncompatibleUnit");
            tc.verifyError(@() unit("K/s").as("°C/s"),"ANA:Units:IncompatibleUnit");
            tc.verifyError(@() unit("dB").as("1"),"ANA:Units:IncompatibleUnit");
        end

        function asAffine(tc)
            %ASAFFINE   Determine the composed multiplicative and additive terms.
            import ana.units.unit
            [other,scale,offset] = unit("°C").as("K");
            tc.verifyTrue(other == unit.K);
            tc.verifyEqual(scale,0);
            tc.verifyEqual(offset,273.15);
            [~,scale,offset] = unit("°C").as("°F");
            tc.verifyEqual(10^scale,9/5,'RelTol',1e-14);
            tc.verifyEqual(offset,32,'AbsTol',1e-12);
            [~,scale,offset] = unit("K").as("m°C");
            tc.verifyEqual(scale,3);
            tc.verifyEqual(offset,-273150,'AbsTol',1e-9);
            [~,scale,offset] = unit("°F").as("°F");
            tc.verifyEqual(scale,0);
            tc.verifyEqual(offset,0);
            [~,scale,offset] = unit("mm").as("m");
            tc.verifyEqual(scale,-3);
            tc.verifyEqual(offset,0);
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
