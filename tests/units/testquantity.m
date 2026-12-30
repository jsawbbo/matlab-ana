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
                "(0.1 1.0 2.0) cm", [0.1 1 2], "cm"
                "(0.1; 1.0; 2.0) cm", [0.1;1;2], "cm"
                "(1, 2; 3 4) mm", [1 2;3 4], "mm"
                "(-1e-3 +2E3 .5) V", [-1e-3 2e3 .5], "V"
                "(NaN)", NaN, ""
                "(NaN Inf -Inf)", [NaN Inf -Inf], ""
                "() m", [], "m"
                "(1e8 2×10⁻³; -3 × 10⁺², .4) m", [1e8 2e-3;-300 .4], "m"
                "(1 2) (m/s)", [1 2], "m*s^-1"
                "[0.1 1.0 2.0] cm", [0.1 1 2], "cm"
                "[0.1; 1.0; 2.0] cm", [0.1;1;2], "cm"
                "[1, 2; 3 4] mm", [1 2;3 4], "mm"
                "[-1e-3 +2E3 .5] V", [-1e-3 2e3 .5], "V"
                "[NaN Inf -Inf]", [NaN Inf -Inf], ""
                "[] m", [], "m"
                "3", 3, ""
                "[1e8 2×10⁻³; -3 × 10⁺², .4] m", [1e8 2e-3;-300 .4], "m"
                "1eV", 1, "eV"
            };
            for k = 1:size(cases,1)
                q = quantity(cases{k,1});
                tc.verifyTrue(isequaln(q.Value,cases{k,2}));
                tc.verifyEqual(q.Exponent,0);
                tc.verifyEqual(string(q.Unit,Style="ASCII"),cases{k,3});
            end
        end

        function formatting(tc)
            %FORMATTING   Preserve array shape and double precision in text.
            import ana.units.quantity
            q = quantity([1 2;3 4],"mm");
            tc.verifyEqual(string(q,Style="ASCII"),"(1, 2; 3, 4) mm");
            tc.verifyEqual(string(q,Style="Unicode"), ...
                "(1, 2; 3, 4)" + string(char(8239)) + "mm");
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
                    "[1+2] m","[1:3] m","[sin(1)] m","[1 2] bogus", ...
                    "(1 2","(1;2 3)","(1,,2)","(1;)","(1 2]", ...
                    "(1+2) m","(1:3) m","(sin(1)) m","(1 2) bogus", ...
                    "(1²) m","(1×10⁸2) m","(1×10⁸⁻²) m","(1e2×10⁸) m"]
                tc.verifyError(@() quantity(str),"ANA:Units:InvalidSyntax");
            end
        end

        function scientificNotation(tc)
            %SCIENTIFICNOTATION   Reject malformed numerical exponents.
            import ana.units.quantity
            for str = ["1×10 m","1×10⁻ m","1×10⁸⁻² m","1*10^8 m", ...
                    "1×10^8 m","[1×10⁸;2×10] m","[1e2×10⁸] m", ...
                    "[1 2]×10⁻ m","[1 2]e","[1 2]e8e2 m"]
                tc.verifyError(@() quantity(str),"ANA:Units:InvalidSyntax");
            end
            q = quantity("1" + string(char(8239)) + "×" + string(char(8201)) + "10⁸ m");
            tc.verifyEqual(q.Value,1);
            tc.verifyEqual(q.Exponent,8);
            cases = {
                "1.0×10⁸ m",1,8,"m"
                "1.0e8 m",1,8,"m"
                "-1.25 × 10⁻⁶m",-1.25,-6,"m"
                ".5×10⁺²",.5,2,""
                "1×10⁰ m²",1,0,"m^2"
                "(1 2; 3 4)×10⁻⁹ m",[1 2;3 4],-9,"m"
                "(1e2 2×10⁻³)e8 m",[100 .002],8,"m"
                "()e-3 m",[],-3,"m"
                "[1 2; 3 4]×10⁻⁹ m",[1 2;3 4],-9,"m"
                "[1e2 2×10⁻³]e8 m",[100 .002],8,"m"
                "[]e-3 m",[],-3,"m"
                "1.7×10³⁰⁸",1.7,308,""
                "1×10⁻³²³",1,-323,""
            };
            for k = 1:size(cases,1)
                [value,unit,exponent] = quantity.parse(cases{k,1});
                tc.verifyEqual(value,cases{k,2});
                tc.verifyEqual(exponent,cases{k,3});
                tc.verifyEqual(string(unit,Style="ASCII"),cases{k,4});
                q = quantity(cases{k,1});
                tc.verifyEqual(q.Value,value);
                tc.verifyEqual(q.Exponent,exponent);
                tc.verifyEqual(q.Unit,unit);
            end
        end

        function exponentFormatting(tc)
            %EXPONENTFORMATTING   Preserve mantissas and shared exponent.
            import ana.units.quantity
            q = quantity(1.5,"m",Exponent=8);
            tc.verifyEqual(string(q,Style="ASCII"),"1.5e8 m");
            tc.verifyEqual(string(q,Style="Unicode"),"1.5×10⁸" + string(char(8239)) + "m");
            tc.verifyEqual(string(q,Style="HTML"),"1.5×10<sup>8</sup>" + string(char(8239)) + "m");
            q = quantity([1 2],"m",Exponent=-9);
            tc.verifyEqual(string(q,Style="ASCII"),"(1, 2)e-9 m");
            for val = {1.5,1e-20,realmin,realmax,NaN,Inf,-Inf,[],[1e-20 1e20]}
                for exponent = [-9 0 8]
                    q = quantity(val{1},"m",Exponent=exponent);
                    for style = ["ASCII","Unicode"]
                        r = quantity(string(q,Style=style));
                        tc.verifyTrue(isequaln(r.Value,q.Value));
                        tc.verifyEqual(r.Exponent,q.Exponent);
                        tc.verifyTrue(r.Unit == q.Unit);
                    end
                end
            end
        end

        function exponentConversion(tc)
            %EXPONENTCONVERSION   Combine prefixes, governor scales and exponents.
            import ana.units.quantity
            q = quantity("1.5×10⁸ mm");
            tc.verifyEqual(double(q),1.5e8);
            r = q.as("m",Exponent=5);
            tc.verifyEqual(r.Value,1.5);
            tc.verifyEqual(r.Exponent,5);
            tc.verifyEqual(double(r),1.5e5);
            r = q.as("km",Exponent=2);
            tc.verifyEqual(r.Value,1.5);
            tc.verifyEqual(r.Exponent,2);
            tc.verifyEqual(q.as("m").Value,1.5e5);
            r = quantity(1,"KiB",Exponent=3).as("kB",Exponent=3);
            tc.verifyEqual(r.Value,1.024,'AbsTol',1e-14);
            r = quantity("1e2°C").as("K",Exponent=2);
            tc.verifyEqual(r.Value,3.7315,'AbsTol',1e-14);
            tc.verifyEqual(r.as("°C",Exponent=2).Value,1,'AbsTol',1e-14);
            tc.verifyEqual(double(quantity(1e-300,"m",Exponent=400)),1e100,'RelTol',1e-14);
            tc.verifyEqual(double(quantity(1e300,"m",Exponent=-400)),1e-100,'RelTol',1e-14);
            tc.verifyEqual(double(quantity(0,"m",Exponent=400)),0);
            tc.verifyEqual(double(quantity(Inf,"m",Exponent=-400)),Inf);
            tc.verifyEqual(quantity(1,"m",Exponent=400).as("km",Exponent=397).Value,1);
        end

        function exponentArithmetic(tc)
            %EXPONENTARITHMETIC   Preserve and combine shared scales.
            import ana.units.quantity
            import ana.units.unit
            import ana.type.rational
            a = quantity([1 2],"m",Exponent=3);
            b = quantity([2 4],"km",Exponent=0);
            r = a+b;
            tc.verifyEqual(r.Value,[3 6]);
            tc.verifyEqual(r.Exponent,3);
            tc.verifyTrue(r.Unit == unit.m);
            r = b-a;
            tc.verifyEqual(r.Value,[1 2]);
            tc.verifyEqual(r.Exponent,0);
            tc.verifyTrue(all(b>a));
            tc.verifyTrue(all(a == quantity([1000 2000],"m")));
            r = a.*quantity([3 4],"s",Exponent=-2);
            tc.verifyEqual(r.Value,[3 8]);
            tc.verifyEqual(r.Exponent,1);
            tc.verifyTrue(r.Unit == unit("m*s"));
            r = a./quantity([1 2],"s",Exponent=-2);
            tc.verifyEqual(r.Value,[1 1]);
            tc.verifyEqual(r.Exponent,5);
            r = quantity([1 2],"s",Exponent=-2).\a;
            tc.verifyEqual(r.Value,[1 1]);
            tc.verifyEqual(r.Exponent,5);
            r = quantity([4 9],"m^2",Exponent=3).^rational(1,2);
            tc.verifyEqual(r.Exponent,1);
            tc.verifyEqual(r.Value,[2 3]*sqrt(10),'RelTol',1e-14);
            tc.verifyTrue(r.Unit == unit.m);
            r = quantity([1 2;0 2],"m",Exponent=2)^2;
            tc.verifyEqual(r.Value,[1 6;0 4]);
            tc.verifyEqual(r.Exponent,4);
            r = quantity([1 2;0 2],"m",Exponent=2)*quantity([2;4],"s",Exponent=-3);
            tc.verifyEqual(r.Value,[10;8]);
            tc.verifyEqual(r.Exponent,-1);
            r = -a;
            tc.verifyEqual(r.Value,[-1 -2]);
            tc.verifyEqual(r.Exponent,3);
            r = quantity("1e2°C") + quantity("2e1K");
            tc.verifyEqual(r.Exponent,2);
            tc.verifyEqual(r.Value,1.2,'AbsTol',1e-14);
            tc.verifyTrue(r.Unit == unit("°C"));
        end

        function displayArrays(tc)
            %DISPLAYARRAYS   Display valid quantities without a text serialization.
            import ana.units.quantity
            for val = {reshape(1:24,[2 3 4]),zeros(0,2)}
                q = quantity(val{1},"m",Exponent=7);
                tc.verifyError(@() string(q),"ANA:Units:InvalidArgument");
                output = evalc('disp(q)');
                tc.verifyTrue(contains(output,"Unit: m"));
                tc.verifyTrue(contains(output,"Exponent: 7"));
                tc.verifyEqual(q.Value,val{1});
            end
            q = quantity(1,"m");
            output = evalc('disp(q)');
            tc.verifyTrue(contains(output,"1"));
            tc.verifyTrue(contains(output,"m"));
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
