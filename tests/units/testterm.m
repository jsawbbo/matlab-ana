classdef testterm < matlab.unittest.TestCase
    %TESTTERM   Parsing elementary unit exponents.

    methods(Test)
        function asciiIntegers(tc)
            %ASCIIINTEGERS   Signed and multidigit integer exponents.
            tc.verifyExponent('m^12',12,1,4);
            tc.verifyExponent('m^-12',-12,1,5);
            tc.verifyExponent('m^+2',2,1,4);
            tc.verifyExponent('m^0',0,1,3);
            tc.verifyExponent('m^2/s',2,1,3);
        end

        function asciiFractions(tc)
            %ASCIIFRACTIONS   Parenthesized rational exponents.
            tc.verifyExponent('m^(2/3)',2,3,7);
            tc.verifyExponent('m^(-12/8)',-3,2,9);
            tc.verifyExponent('m^(1/2)/s',1,2,7);
            [term,len] = ana.units.term.parse('m^(2/3)', ...
                Exponent=ana.type.rational(-1,2));
            tc.assertClass(term,'ana.units.term');
            tc.verifyEqual(term.Exponent.Numerator,-1);
            tc.verifyEqual(term.Exponent.Denominator,3);
            tc.verifyEqual(len,7);
        end

        function invalidAscii(tc)
            %INVALIDASCII   Reject incomplete or undefined exponents.
            inputs = {'m^','m^+','m^()','m^(1/)','m^(1/2','m^(1/0)'};
            for k = 1:numel(inputs)
                [term,len] = ana.units.term.parse(inputs{k});
                tc.verifyEmpty(term);
                tc.verifyEqual(len,0);
            end
        end

        function consumedLength(tc)
            %CONSUMEDLENGTH   Check unadorned and superscript terms.
            tc.verifyExponent('m',1,1,1);
            tc.verifyExponent('m²',2,1,2);
            tc.verifyExponent('m⁻¹²',-12,1,4);
        end
    end

    methods(Access=private)
        function verifyExponent(tc,str,n,d,expectedLength)
            %VERIFYEXPONENT   Check the fraction and consumed length.
            [term,len] = ana.units.term.parse(str);
            tc.assertClass(term,'ana.units.term');
            tc.verifyEqual(term.Name,"m");
            tc.verifyEqual(term.Exponent.Numerator,n);
            tc.verifyEqual(term.Exponent.Denominator,d);
            tc.verifyEqual(len,expectedLength);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
