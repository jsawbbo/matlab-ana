classdef prefix
    %ana.units.prefix   Unit prefixes.
    %
    %   Represents decimal and binary unit prefixes as integer powers
    %   of their respective bases.
    %
    %   An exponent of zero represents the absence of a prefix.
    %
    %   Prefixes are independent of units and quantities.
    %
    %See also: https://ucum.org/ucum#section-Prefixes

    properties(Constant,Hidden)
        quetta  = ana.units.prefix(Exponent=30)
        ronna = ana.units.prefix(Exponent=27)
        yotta = ana.units.prefix(Exponent=24)
        zetta = ana.units.prefix(Exponent=21)
        exa = ana.units.prefix(Exponent=18)
        peta = ana.units.prefix(Exponent=15)
        tera = ana.units.prefix(Exponent=12)
        giga = ana.units.prefix(Exponent=9)
        mega = ana.units.prefix(Exponent=6)
        kilo = ana.units.prefix(Exponent=3)
        hecto = ana.units.prefix(Exponent=2)
        deka = ana.units.prefix(Exponent=1)
        deci = ana.units.prefix(Exponent=-1)
        centi = ana.units.prefix(Exponent=-2)
        milli = ana.units.prefix(Exponent=-3)
        micro = ana.units.prefix(Exponent=-6)
        nano = ana.units.prefix(Exponent=-9)
        pico = ana.units.prefix(Exponent=-12)
        femto = ana.units.prefix(Exponent=-15)
        atto = ana.units.prefix(Exponent=-18)
        zepto = ana.units.prefix(Exponent=-21)
        yocto = ana.units.prefix(Exponent=-24)
        ronto = ana.units.prefix(Exponent=-27)
        quecto = ana.units.prefix(Exponent=30)

        UNICODE = ["q";"r";"y";"z";"a";"f";"p";"n";"µ";"m";"c";"d";"";"da";"h";"k";"M";"G";"T";"P";"E";"Z";"Y";"R";"Q"];
        ASCII = ["q";"r";"y";"z";"a";"f";"p";"n";"u";"m";"c";"d";"";"da";"h";"k";"M";"G";"T";"P";"E";"Z";"Y";"R";"Q"];
        CASEI = ["QO";"RO";"YO";"ZO";"A";"F";"P";"N";"U";"M";"C";"D";"";"DA";"H";"K";"MA";"GA";"TR";"PT";"EX";"ZA";"YA";"RA";"QA"];

        EXPONENTS = [-30:3:-3, -2:2, 3:3:30];
    end

    properties(SetAccess=immutable)
        Exponent (1,1) double = 0
        Base (1,1) double {mustBeMember(Base,[2,10])} = 10
    end

    %% HELPER
    methods(Static)
        function [exponent,residual] = floor(exponent)
            %NEAREST    Calculate engineering prefix and residual exponent.
            %
            if exponent > 30
                residual = exponent - 30;
                exponent = 30;
                return
            elseif exponent < -30
                residual = exponent + 30;
                exponent = -30;
                return
            end

            if abs(exponent) <= 3
                residual = 0;
                return
            end

            three = floor((exponent)/3);

            residual = exponent - 3 * three;
            exponent = 3 * three;
        end
    end

    methods
        function idx = symbolIndex(obj)
            idx = find(obj.Exponent == ana.units.prefix.EXPONENTS, 1);
        end
    end

    %% PARSER
    methods(Static)
        function [pre,len] = parse(str)
            %ana.units.prefix.parse     Parse a string for a prefix.
            %
            % FIXME
            %
            arguments(Input)
                str (1,1) string
            end
            arguments(Output)
                pre ana.units.prefix 
                len (1,1) double 
            end
            
            muidx = 9; assert(ana.units.prefix.ASCII(9) == 'u', "ANA:Units:InternalError", "Invalid index for ASCII u.");

            if strlength(str) == 0
                pre = [];
                len = 0;
                return;
            end

            EXPONENTS = ana.units.prefix.EXPONENTS;

            % BASE
            base = 10;
            baselen = 0;
            if (strlength(str) > 1) && any(extract(str,2) == ["i","I"])
                base = 2;
                baselen = 1;
            end
           
            % UNICODE
            UNICODE = ana.units.prefix.UNICODE;
            for k = 1:numel(UNICODE)
                p = UNICODE(k);
                len = strlength(p);
                if (len > 0) && startsWith(str, p)
                    pre = ana.units.prefix(Exponent=EXPONENTS(k),Base=base);
                    len = len + baselen;
                    return
                end
            end
            if startsWith(str, ana.unicode.symbol.mu)
                pre = ana.units.prefix(Exponent=EXPONENTS(muidx),Base=base);
                len = 1 + baselen;
                return
            end

            % ASCII
            if startsWith(str, "u")
                pre = ana.units.prefix(Exponent=EXPONENTS(muidx),Base=base);
                len = 1 + baselen;
                return
            end

            % CASEI
            CASEI = ana.units.prefix.CASEI;
            for k = 1:numel(CASEI)
                p = CASEI(k);
                len = strlength(p);
                if (len > 0) && startsWith(str, p)
                    pre = ana.units.prefix(Exponent=EXPONENTS(k),Base=base);
                    len = len + baselen;
                    return
                end
            end

            % not found
            pre = [];
            len = 0;
        end
    end

    %% PUBLIC
    methods
        function obj = prefix(options)
            %PREFIX     Create an instance of this class.
            %
            arguments
                options.Exponent (1,1) double ...
                    {mustBeReal,mustBeFinite,mustBeInteger} = 0
                options.Base (1,1) double {mustBeMember(options.Base,[2,10])} = 10
            end

            [~,residual] = ana.units.prefix.floor(options.Exponent);
            if residual ~= 0
                error("ANA:Units:InvalidPrefixExponent", "Given exponent does not match an SI prefix.")
            end
            obj.Exponent = options.Exponent;
            obj.Base = options.Base;
        end

        function s = string(obj,options)
            %STRING
            %
            arguments
                obj (1,1) ana.units.prefix
                options.Unicode (1,1) logical = ana.default.Unicode
            end

            if obj.Base == 2 && (obj.Exponent == 0)
                bin = "i";
            else
                bin = "";
            end

            idx = obj.symbolIndex();
            if options.Unicode
                s = ana.units.prefix.UNICODE(idx) + bin;
            else
                s = ana.units.prefix.ASCII(idx) + bin;
            end
        end

        function res = double(obj)
            res = obj.Base ^ obj.Exponent;
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
