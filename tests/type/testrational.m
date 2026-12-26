classdef testrational < matlab.unittest.TestCase
    %TESTRATIONAL   Fraction arithmetic and comparisons.
    methods (Test)
        function signsAndReduction(tc)
            %SIGNSANDREDUCTION   Keep the sign in the reduced numerator.
            a = ana.type.rational(2,-4);
            b = ana.type.rational(1,6);
            tc.verifyFraction(a,-1,2);
            tc.verifyFraction(ana.type.rational(0,-3),0,1);
            tc.verifyFraction(ana.type.rational(-4,-2),2,1);
            tc.verifyEqual((+a),a);
            tc.verifyFraction(-a,1,2);
            tc.verifyFraction(a+b,-1,3);
            tc.verifyFraction(a-b,-2,3);
            tc.verifyFraction(a-a,0,1);
        end

        function conversions(tc)
            %CONVERSIONS   Check numeric conversion and integral values.
            a = ana.type.rational(uint8(1),uint8(3));
            tc.verifyEqual(double(a),1/3);
            tc.verifyFalse(a.isintegral());
            b = ana.type.rational(4,2);
            tc.verifyTrue(b.isintegral());
            tc.verifyFraction(b,2,1);
            tc.verifyFraction(ana.type.rational(0.5),1,2);
        end

        function scalarProductsAndQuotients(tc)
            %SCALARPRODUCTSANDQUOTIENTS   Both forms respect operand order.
            a = ana.type.rational(2,3);
            b = ana.type.rational(-3,4);
            tc.verifyFraction(a*b,-1,2);
            tc.verifyFraction(a.*b,-1,2);
            tc.verifyFraction(a/b,-8,9);
            tc.verifyFraction(a./b,-8,9);
            tc.verifyFraction(a\b,-9,8);
            tc.verifyFraction(a.\b,-9,8);
        end

        function mixedArithmetic(tc)
            %MIXEDARITHMETIC   Convert numeric operands on either side.
            a = ana.type.rational(uint8(1),uint8(3));
            tc.verifyFraction(0.5+a,5,6);
            tc.verifyFraction(a-uint8(1),-2,3);
            tc.verifyFraction(2*a,2,3);
            tc.verifyFraction(1/a,3,1);
            tc.verifyFraction(a/2,1,6);
        end

        function integerPowers(tc)
            %INTEGERPOWERS   Negative exponents invert the fraction.
            a = ana.type.rational(-2,3);
            tc.verifyFraction(a^0,1,1);
            tc.verifyFraction(a.^2,4,9);
            tc.verifyFraction(a^(-3),-27,8);
            tc.verifyFraction(2^ana.type.rational(4,2),4,1);
            tc.verifyError(@() a^0.5,"ANA:Rational:NonIntegerExponent");
        end

        function compareValues(tc)
            %COMPAREVALUES   Equivalent representations compare equal.
            a = ana.type.rational(2,-4);
            b = ana.type.rational(-1,2);
            tc.verifyTrue(a == b);
            tc.verifyFalse(a ~= b);
            tc.verifyTrue(a <= b);
            tc.verifyTrue(a >= b);
            tc.verifyTrue(a < 0);
            tc.verifyTrue(0 > a);
            tc.verifyFalse(a > b);
            tc.verifyTrue(-0.5 == a);
        end

        function arrayConstruction(tc)
            %ARRAYCONSTRUCTION   Expand components and retain native indexing.
            a = ana.type.rational([1; 2],[2 -3]);
            tc.verifySize(a,[2 2]);
            tc.verifyFraction(a(2,1),1,1);
            tc.verifyEqual(string(a),["1/2" "-1/3"; "1" "-2/3"]);
            tc.verifyEqual(isintegral(a),[false false; true false]);
            tc.verifyEqual(double(a(:,2)),[-1; -2]/3);
            a(1,2) = ana.type.rational();
            tc.verifyFraction(a(1,2),0,1);
            tc.verifyEqual(string(ana.type.rational([0.5 0.25])),["1/2" "1/4"]);
        end

        function arrayArithmetic(tc)
            %ARRAYARITHMETIC   Exercise mixed operands and singleton dimensions.
            a = ana.type.rational([1; -2],3);
            b = ana.type.rational([1 3],2);
            tc.verifyEqual(string(a+b),["5/6" "11/6"; "-1/6" "5/6"]);
            tc.verifyEqual(string([1 2]-a),["2/3" "5/3"; "5/3" "8/3"]);
            tc.verifyEqual(string(a.*b),["1/6" "1/2"; "-1/3" "-1"]);
            tc.verifyEqual(string(a./b),["2/3" "2/9"; "-4/3" "-4/9"]);
            tc.verifyEqual(b.\a,a./b);
            tc.verifyEqual(2*a,a.*2);
            tc.verifyEqual(a/2,2\a);
            tc.verifyEqual(string(a.^[-1 0 2]),["3" "1" "1/9"; "-3/2" "1" "4/9"]);
            tc.verifyEqual(a < [0 1],[false true; true true]);
            tc.verifyEqual([1 -2] == 3*a,logical(eye(2)));
            tc.verifyError(@() a*b,"ANA:Rational:MatrixOperation");
            tc.verifyError(@() a./[1 0],"ANA:Rational:DivisionByZero");
            tc.verifyError(@() a.^[1 0.5],"ANA:Rational:NonIntegerExponent");
        end

        function arrayShapes(tc)
            %ARRAYSHAPES   Preserve empty and higher-dimensional shapes.
            a = ana.type.rational(zeros(0,3));
            tc.verifySize(a,[0 3]);
            tc.verifySize(double(a+1),[0 3]);
            tc.verifySize(string(a),[0 3]);
            b = ana.type.rational(reshape(1:6,1,2,3),2);
            tc.verifySize(b.*[1; 2],[2 2 3]);
            tc.verifyEqual(double(b),reshape(1:6,1,2,3)./2);
        end

        function exactIntegers(tc)
            %EXACTINTEGERS   Preserve int64 values beyond double precision.
            n = int64(flintmax)+int64(1);
            a = ana.type.rational(n);
            tc.verifyFraction(a,n,1);
            tc.verifyFraction(a-flintmax,1,1);
            tc.verifyTrue(a > flintmax);
            tc.verifyFraction(ana.type.rational(1,n)*n,1,1);
            tc.verifyFraction(ana.type.rational(-2)^63,intmin('int64'),1);
            low = ana.type.rational(intmin('int64'));
            tc.verifyFraction(low/low,1,1);
            tc.verifyFraction(ana.type.rational(2,intmin('int64')),-1,2^62);
        end

        function overflow(tc)
            %OVERFLOW   Reject saturation during conversion and arithmetic.
            id = "ANA:Rational:Overflow";
            a = ana.type.rational(intmax('int64'));
            tc.verifyError(@() ana.type.rational(uint64(2^63)),id);
            tc.verifyError(@() ana.type.rational(2^63,1),id);
            tc.verifyError(@() a+1,id);
            tc.verifyError(@() a*2,id);
            tc.verifyError(@() ana.type.rational(2)^63,id);
            tc.verifyError(@() -ana.type.rational(intmin('int64')),id);
        end

        function divisionByZero(tc)
            %DIVISIONBYZERO   Reject a zero divisor in either direction.
            tc.verifyError(@() ana.type.rational(1,0),"ANA:Rational:DivisionByZero");
            z = ana.type.rational(0,3);
            tc.verifyError(@() 1/z,"ANA:Rational:DivisionByZero");
            tc.verifyError(@() z\1,"ANA:Rational:DivisionByZero");
            tc.verifyError(@() z^(-1),"ANA:Rational:DivisionByZero");
        end
    end

    methods(Access=private)
        function verifyFraction(tc,value,n,d)
            %VERIFYFRACTION   Check the representation independently of eq.
            tc.verifyClass(value,'ana.type.rational');
            tc.verifyEqual(value.Numerator,int64(n));
            tc.verifyEqual(value.Denominator,int64(d));
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
