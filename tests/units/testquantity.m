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

        function sumsAndComparisons(tc)
            %SUMSANDCOMPARISONS   Expand arrays in a common unit.
            import ana.units.quantity
            a = quantity([1;2],"m");
            b = quantity([1 3],"m");
            r = a+b;
            tc.verifyEqual(r.Value,[2 4;3 5]);
            tc.verifyTrue(r.Unit == a.Unit);
            tc.verifyEqual(double(a-b),[0 -2;1 -1]);
            tc.verifyEqual(double(-a),[-1;-2]);
            tc.verifyEqual(double(+a),[1;2]);
            tc.verifyEqual(a == b,logical([1 0;0 0]));
            tc.verifyEqual(a ~= b,logical([0 1;1 1]));
            tc.verifyEqual(a < b,logical([0 1;0 1]));
            tc.verifyEqual(a >= b,logical([1 0;1 0]));
            tc.verifyFalse(quantity(NaN) <= 1);
            tc.verifyTrue(2 > quantity(1));
            tc.verifyEqual(double(3-quantity([1 2])),[2 1]);
        end

        function productsAndRatios(tc)
            %PRODUCTSANDRATIOS   Combine units and respect operand order.
            import ana.units.quantity
            import ana.units.unit
            d = quantity([6 12],"m");
            t = quantity([2 3],"s");
            v = d./t;
            tc.verifyEqual(v.Value,[3 4]);
            tc.verifyTrue(v.Unit == unit("m/s"));
            tc.verifyEqual(t.\d,v);
            tc.verifyEqual(v.*t,d);
            tc.verifyEqual(2*d,quantity([12 24],"m"));
            tc.verifyEqual(d/2,quantity([3 6],"m"));
            tc.verifyEqual(1./t,quantity([1/2 1/3],"s^-1"));
            ratio = d./d;
            tc.verifyTrue(ratio.Unit == unit.one);
        end

        function matricesAndPowers(tc)
            %MATRICESANDPOWERS   Distinguish array operations from matrix algebra.
            import ana.units.quantity
            import ana.type.rational
            a = quantity([1 2;0 2],"m");
            b = quantity([2;4],"s");
            tc.verifyEqual(a*b,quantity([10;8],"m*s"));
            tc.verifyEqual(a\b,quantity([-2;2],"s/m"));
            tc.verifyEqual(a^2,quantity([1 6;0 4],"m^2"));
            tc.verifyEqual(a.^2,quantity([1 4;0 4],"m^2"));
            tc.verifyEqual(quantity([4 9],"m^2").^rational(1,2),quantity([2 3],"m"));
        end

        function mixedScales(tc)
            %MIXEDSCALES   Add, subtract and compare across compatible scales.
            import ana.units.quantity
            a = quantity(1,"m");
            b = quantity(20,"cm");
            tc.verifyEqual(double(a+b),1.2,'AbsTol',1e-14);
            tc.verifyEqual(b-a,quantity(-80,"cm"));
            tc.verifyTrue(a > b);
            tc.verifyTrue(a == quantity(100,"cm"));
        end

        function affineArithmetic(tc)
            %AFFINEARITHMETIC   Apply offsets once, before combining readings.
            import ana.units.quantity
            import ana.units.unit
            c = quantity("10°C");
            k = quantity("10K");
            r = c+k;
            tc.verifyTrue(r.Unit == c.Unit);
            tc.verifyEqual(r.Value,20,'AbsTol',1e-12);
            tc.verifyEqual(double(k+c),293.15,'AbsTol',1e-12);
            tc.verifyEqual(c-c,quantity(0,"K"));
            tc.verifyTrue(c == quantity(283.15,"K"));
            tc.verifyTrue(c > k);
            r = quantity([0 1000],"m°C") .* 2;
            tc.verifyTrue(r.Unit == unit.K);
            tc.verifyEqual(r.Value,[546.3 548.3],'AbsTol',1e-12);
            r = quantity("32°F") / quantity("273.15K");
            tc.verifyTrue(r.Unit == unit.one);
            tc.verifyEqual(r.Value,1,'AbsTol',1e-12);
            r = c^2;
            tc.verifyTrue(r.Unit == unit("K^2"));
            tc.verifyEqual(r.Value,283.15^2,'RelTol',1e-14);
        end

        function arithmeticRestrictions(tc)
            %ARITHMETICRESTRICTIONS   Reject incompatible dimensions and governors.
            import ana.units.quantity
            a = quantity(1,"m");
            tc.verifyError(@() a < quantity(1,"s"),"ANA:Units:IncompatibleUnits");
            tc.verifyError(@() a+1,"ANA:Units:IncompatibleUnits");
            tc.verifyError(@() quantity(2,"°C/s")*3,"ANA:Units:IncompatibleUnit");
            tc.verifyError(@() quantity(1,"dB") == quantity(1,"dB"),"ANA:Units:IncompatibleUnit");
            tc.verifyError(@() quantity(1,"dB")^2,"ANA:Units:IncompatibleUnit");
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
            tc.verifyError(@() quantity(1,"dB").as("1"),"ANA:Units:IncompatibleUnit");
            tc.verifyError(@() quantity(1,"°C/s").as("K/s"),"ANA:Units:IncompatibleUnit");
            tc.verifyError(@() quantity(1,"K^2").as("°C^2"),"ANA:Units:IncompatibleUnit");
        end

        function affineConversion(tc)
            %AFFINECONVERSION   Convert absolute temperatures in both directions.
            import ana.units.quantity
            q = quantity("1°C");
            tc.verifyEqual(double(q),1);
            k = q.as("K");
            tc.verifyEqual(k.Value,274.15,'AbsTol',1e-12);
            f = q.as("K").as("°F");
            tc.verifyEqual(f.Value,33.8,'AbsTol',1e-12);
            tc.verifyEqual(double(f.as("°C")),1,'AbsTol',1e-12);
            tc.verifyEqual(double(quantity("10°F").as("K")),260.9277777777778,'AbsTol',1e-12);
            tc.verifyEqual(double(quantity(0,"Cel").as("K")),273.15,'AbsTol',1e-12);
            tc.verifyEqual(double(quantity(1000,"m°C").as("K")),274.15,'AbsTol',1e-12);
            tc.verifyEqual(double(quantity(274.15,"K").as("m°C")),1000,'AbsTol',1e-10);
            q = quantity([0 100;-40 20],"°C");
            f = q.as("degF");
            tc.verifyEqual(f.Value,[32 212;-40 68],'AbsTol',1e-12);
            tc.verifyEqual(q.Value,[0 100;-40 20]);
            tc.verifyEqual(double(f.as("°C")),q.Value,'AbsTol',1e-12);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
