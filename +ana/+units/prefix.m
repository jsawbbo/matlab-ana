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

        function s = string(obj)
            %STRING
            %

            if obj.Base == 2
                bin = "i";
            else
                bin = "";
            end

            idx = obj.symbolIndex();
            if ana.default.Unicode
                s = ana.units.prefix.UNICODE(idx) + bin;
            else
                s = ana.units.prefix.ASCII(idx) + bin;
            end
        end

        function res = double(obj)
            res = obj.Base ^ obj.Exponent;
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
    end
end

% yotta 	Y 	Y	YA	1 × 1024 
% zetta 	Z 	Z	ZA	1 × 1021 
% exa 	E 	E	EX	1 × 1018 
% peta 	P 	P	PT	1 × 1015 
% tera 	T 	T	TR	1 × 1012 
% giga 	G 	G	GA	1 × 109 
% mega 	M 	M	MA	1 × 106 
% kilo 	k 	k	K	1 × 103 
% hecto 	h 	h	H	1 × 102 
% deka 	da 	da	DA	1 × 101 
% deci 	d 	d	D	1 × 10-1 
% centi 	c 	c	C	1 × 10-2 
% milli 	m 	m	M	1 × 10-3 
% micro 	μ 	u	U	1 × 10-6 
% nano 	n 	n	N	1 × 10-9 
% pico 	p 	p	P	1 × 10-12 
% femto 	f 	f	F	1 × 10-15 
% atto 	a 	a	A	1 × 10-18 
% zepto 	z 	z	ZO	1 × 10-21 
% yocto 	y 	y	YO	1 × 10-24 

