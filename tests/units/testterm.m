classdef testterm < matlab.unittest.TestCase
    %TESTTERM   Parsing elementary unit exponents.

    methods(Test)
        function formats(tc)
            %FORMATS   Distinguish serialization and display formats.
            term = ana.units.term.parse('um^2');
            tc.verifyEqual(string(term,Format="Unicode"),"µm²");
            tc.verifyEqual(string(term,Format="ASCII"),"um^2");
            tc.verifyEqual(string(term,Format="HTML"),"µm<sup>2</sup>");
            tc.verifyEqual(string(term),string(term,Format=ana.default.UnitStyle));

            term = ana.units.term.parse('um^(1/2)');
            tc.verifyEqual(string(term,Format="Unicode"),"√µm");
            tc.verifyEqual(string(term,Format="ASCII"),"um^(1/2)");
            tc.verifyEqual(string(term,Format="HTML"),"µm<sup>1/2</sup>");

            term = ana.units.term.parse('um^(2/3)');
            tc.verifyEqual(string(term,Format="Unicode"),"µm^(2/3)");
            tc.verifyEqual(string(term,Format="ASCII"),"um^(2/3)");
            tc.verifyEqual(string(term,Format="Unicode",NoPrefix_=true),"m^(2/3)");
        end

        function asciiSymbols(tc)
            %ASCIISYMBOLS   Serialize Unicode symbols using catalog aliases.
            cases = {
                'Ω', "Ohm"
                '°C', "Cel"
                '°', "deg"
                '′', "arcmin"
                '″', "arcsec"
                'Å', "Angstrom"
                '‰', "permille"
            };
            for k = 1:size(cases,1)
                term = ana.units.term.parse(cases{k,1});
                str = string(term,Format="ASCII");
                tc.verifyEqual(str,cases{k,2});
                [other,len] = ana.units.term.parse(str);
                tc.assertClass(other,'ana.units.term');
                tc.verifyEqual(len,strlength(str));
                tc.verifyTrue(other.Dimension == term.Dimension);
                tc.verifyEqual(other.Factor,term.Factor);
                tc.verifyEqual(other.Offset,term.Offset);
            end
        end

        function prefixes(tc)
            %PREFIXES   Match full prefixes and prefer the longest unit.
            cases = {
                'Pa', "Pa", 1
                'cd', "cd", 1
                'min', "min", 1
                'dam', "m", 10
                'mm', "m", 1e-3
                'µm', "m", 1e-6
                'μm', "m", 1e-6
                'um', "m", 1e-6
                'MB', "B", 1e6
                'KiB', "B", 1024
                'MiB', "B", 1048576
            };
            for k = 1:size(cases,1)
                [term,len] = ana.units.term.parse(cases{k,1});
                tc.assertClass(term,'ana.units.term');
                tc.verifyEqual(term.Name,cases{k,2});
                tc.verifyEqual(double(term.Prefix),cases{k,3});
                tc.verifyEqual(len,numel(cases{k,1}));
            end
        end

        function boundaries(tc)
            %BOUNDARIES   Stop before separators and invalid superscripts.
            tc.verifyExponent('m/s',1,1,1);
            tc.verifyExponent('m s',1,1,1);
            tc.verifyExponent('m·s',1,1,1);
            tc.verifyExponent('m²/s³',2,1,2);
            tc.verifyExponent('m⁰',0,1,2);
            tc.verifyExponent('m⁺²',2,1,3);
            tc.verifyExponent('√m',1,2,2);
            tc.verifyExponent('√m³',3,2,3);
            tc.verifyExponent('√m^(2/3)',1,3,8);
            inputs = {'','√','^2','xxm','m⁻','m²⁻³'};
            for k = 1:numel(inputs)
                [term,len] = ana.units.term.parse(inputs{k});
                tc.verifyEmpty(term);
                tc.verifyEqual(len,0);
            end
        end

        function binaryPrefixes(tc)
            %BINARYPREFIXES   Check actual powers of two and round trips.
            symbols = ["Ki","Mi","Gi","Ti","Pi","Ei","Zi","Yi"];
            for k = 1:numel(symbols)
                [pre,len] = ana.units.prefix.parse(symbols(k));
                tc.verifyEqual(len,2);
                tc.verifyEqual(pre.Base,2);
                tc.verifyEqual(pre.Exponent,10*k);
                tc.verifyEqual(double(pre),2^(10*k));
                tc.verifyEqual(string(pre,Unicode=false),symbols(k));
            end
        end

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
            tc.verifyEqual(term.Exponent.Numerator,int64(-1));
            tc.verifyEqual(term.Exponent.Denominator,int64(3));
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
            tc.verifyEqual(term.Exponent.Numerator,int64(n));
            tc.verifyEqual(term.Exponent.Denominator,int64(d));
            tc.verifyEqual(len,expectedLength);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
