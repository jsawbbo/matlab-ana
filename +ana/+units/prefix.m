classdef prefix
    %ana.units.prefix   Unit prefixes.
    %
    %   Represents decimal and binary unit prefixes as integer powers
    %   of their respective bases.
    %
    %   An exponent of zero represents the absence of a prefix.
    %
    %   Prefixes are independent of units and quantities.
    %   Decimal prefixes follow SI and use powers of ten; binary prefixes
    %   are not SI prefixes and use powers of two (Ki = 2^10, Mi = 2^20,
    %   etc.). DOUBLE returns the prefix scale; unit.ScaleLog10 combines
    %   decimal and binary exponents separately for numerical conversion.
    %   Unicode and ASCII differ in the spelling of micro (µ and u).
    %   The parser also recognizes selected
    %   UCUM case-insensitive prefix spellings as a fallback; this is not
    %   a separate UCUM case-insensitive parsing mode.
    %
    %   References:
    %   https://doi.org/10.59161/AUEZ1291 (SI Brochure, section 3)
    %   https://ucum.org/ucum#section-Prefixes (informative)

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
        quecto = ana.units.prefix(Exponent=-30)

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
            %FLOOR   Split a decimal exponent into prefix and residual.
            %
            %   Clamp beyond the supported range [-30,30]. Within +/-3
            %   the input is returned unchanged with zero residual; other
            %   values are split at a lower multiple of three.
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
            %SYMBOLINDEX   Locate the exponent in its base-specific symbol table.
            if obj.Base == 2
                idx = obj.Exponent/10+1;
            else
                idx = find(obj.Exponent == ana.units.prefix.EXPONENTS, 1);
            end
        end
    end

    %% PARSER
    methods(Static)
        function [pre,len] = parse(str)
            %ana.units.prefix.parse     Parse a string for a prefix.
            %
            %   Return the longest recognized prefix at the start of STR
            %   and its consumed length, or an empty prefix array and zero.
            %
            arguments(Input)
                str (1,1) string
            end
            arguments(Output)
                pre ana.units.prefix 
                len (1,1) double 
            end
            
            pre = ana.units.prefix.empty(0,1);
            len = 0;

            % Binary prefixes have their own symbols and powers of two.
            binary = ["Ki","Mi","Gi","Ti","Pi","Ei","Zi","Yi"];
            if strlength(str) >= 2
                idx = find(binary == extractBetween(str,1,2),1);
                if ~isempty(idx)
                    pre = ana.units.prefix(Exponent=10*idx,Base=2);
                    len = 2;
                    return
                end
            end

            % Prefer case-sensitive SI spellings, including ASCII micro.
            % UCUM case-insensitive spellings remain a fallback.
            symbols = [ana.units.prefix.UNICODE; "u"; "μ"; ...
                ana.units.prefix.CASEI];
            exponents = [ana.units.prefix.EXPONENTS, -6, -6, ...
                ana.units.prefix.EXPONENTS];
            lengths = strlength(symbols);
            [~,order] = sort(lengths,'descend');
            for k = reshape(order,1,[])
                if lengths(k) > 0 && startsWith(str,symbols(k))
                    pre = ana.units.prefix(Exponent=exponents(k));
                    len = lengths(k);
                    return
                end
            end
        end
    end

    %% PUBLIC
    methods
        function obj = prefix(options)
            %PREFIX   Construct a decimal or binary unit prefix.
            %
            %   Base defaults to 10 and Exponent to zero (no prefix).
            %   Binary exponents are 0,10,...,80. Only supported decimal
            %   prefix exponents are accepted.
            arguments
                options.Exponent (1,1) double ...
                    {mustBeReal,mustBeFinite,mustBeInteger} = 0
                options.Base (1,1) double {mustBeMember(options.Base,[2,10])} = 10
            end

            if options.Base == 2
                valid = ismember(options.Exponent,0:10:80);
            else
                valid = ismember(options.Exponent,ana.units.prefix.EXPONENTS);
            end
            if ~valid
                error("ANA:Units:InvalidPrefixExponent", "Given exponent does not match an SI prefix.")
            end
            obj.Exponent = options.Exponent;
            obj.Base = options.Base;
        end

        function s = string(obj,options)
            %STRING   Return the prefix symbol, or empty text for no prefix.
            %
            %   Unicode=false selects ASCII micro (u) instead of µ.
            %   The default is ana.default.Unicode. Binary symbols are
            %   identical in both representations.
            arguments
                obj (1,1) ana.units.prefix
                options.Unicode (1,1) logical = ana.default.Unicode
            end

            if obj.Base == 2
                symbols = ["","Ki","Mi","Gi","Ti","Pi","Ei","Zi","Yi"];
                s = symbols(obj.Exponent/10+1);
                return
            end

            idx = obj.symbolIndex();
            if options.Unicode
                s = ana.units.prefix.UNICODE(idx);
            else
                s = ana.units.prefix.ASCII(idx);
            end
        end

        function res = isbase(obj,base)
            %ISBASE     Check which base is used.
            arguments
                obj (1,1) ana.units.prefix
                base (1,1) double {mustBeMember(base,[2,10])} = 10
            end
            res = obj.Base == base;
        end

        function res = double(obj)
            %DOUBLE     Return the numerical scale Base^Exponent.
            res = obj.Base ^ obj.Exponent;
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
