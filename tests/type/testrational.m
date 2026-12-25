classdef testrational < matlab.unittest.TestCase
    %TESTRATIONAL   Scalar fraction arithmetic and comparisons.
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
            tc.verifyEqual(value.Numerator,n);
            tc.verifyEqual(value.Denominator,d);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
