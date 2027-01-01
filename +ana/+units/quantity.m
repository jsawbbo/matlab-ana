classdef quantity
    %ana.units.quantity   Real numerical array associated with one unit.
    %
    %   Value stores a real double array of mantissas, Exponent is a shared
    %   integer base-10 exponent, and Unit is one ana.units.unit.
    %   DOUBLE returns Value scaled by 10^Exponent in the stated unit.
    %   AS explicitly converts to a target unit and exponent (default zero).
    %
    %   Text accepts scalar numbers and parenthesized 2-D arrays with a common
    %   optional unit, including e notation and Unicode scientific notation
    %   (1.0×10⁸). A scalar exponent or an exponent after the closing
    %   parenthesis is stored separately; exponents inside parentheses belong
    %   to individual elements. Square brackets are accepted on input for
    %   compatibility. No MATLAB expressions are evaluated.
    %
    %   Addition, subtraction and comparisons implicitly convert compatible
    %   units to a common scale. Products, divisions and rational powers
    %   combine units symbolically and follow MATLAB matrix/array semantics.
    %   Plain numeric operands are dimensionless. Offset readings are first
    %   converted to the ANA basis; addition returns the left operand's unit,
    %   while differences are expressed on the left operand's linear scale.
    %   Sums and differences retain the left exponent; products add exponents,
    %   quotients subtract them, and powers incorporate fractional residuals.
    %   ANA does not distinguish absolute temperatures from differences.
    %   Conversion and arithmetic use double precision: rounding can affect
    %   exact comparisons and cancellation, including across unit scales.
    %
    %   Examples:
    %       quantity("1.0×10⁸ m").as("km",Exponent=5)
    %       quantity("(1 2; 3 4)×10⁻⁹ m")
    %       quantity("(1 2; 3 4) cm").as("mm")
    %       quantity("1°C").as("K").as("°F")
    %
    %   See also ana.units.unit, ana.units.unit.basis.

    %% PROPERTIES
    properties
        Value double {mustBeReal} = [] % Mantissas.
        Exponent (1,1) double {mustBeReal,mustBeFinite,mustBeInteger} = 0 % Shared power of ten.
        Unit (1,1) ana.units.unit = ana.units.unit() % Common unit.
    end

    %% MATLAB
    methods(Hidden)
        function disp(obj)
            %DISP   Display text when possible, otherwise the array and unit.
            if ~isscalar(obj)
                builtin('disp',obj);
                return
            end
            value = obj.Value;
            if ismatrix(value) && (~isempty(value) || isequal(size(value),[0 0]))
                fprintf("    %s\n", string(obj));
            else
                disp(value)
                name = string(obj.Unit);
                if strlength(name) == 0
                    name = "1";
                end
                fprintf("    Exponent: %.0f\n", obj.Exponent);
                fprintf("    Unit: %s\n", name);
            end
        end

        function display(obj) %#ok<DISPLAY>
            %DISPLAY   Display the variable name, class and quantity contents.
            ana.type.display(obj, inputname(1));
        end
    end

    %% PARSER
    methods(Static)
        function [value,unit,exponent] = parse(str)
            %PARSE   Read a complete scalar or rectangular numeric array and unit.
            %   Columns are separated by spaces or commas, rows by semicolons.
            %   Accept decimals, signed Inf and NaN, e/E exponents and
            %   Unicode ×10 followed by a signed superscript integer.
            %   Whitespace around × is optional; e.g. 1.0 × 10⁻⁸ m.
            %   Return the mantissa array, unit and common base-10 exponent.
            %   An exponent after a scalar or the closing parenthesis is
            %   common; individual entries may also use scientific notation.
            %   Square brackets are accepted as an alternative on input.
            %   Invalid syntax raises ANA:Units:InvalidSyntax.
            arguments
                str (1,1) string
            end
            if ismissing(str)
                error("ANA:Units:InvalidSyntax", "Missing quantity text.")
            end

            % Normalize typographic whitespace for the numeric grammar only.
            str = char(str);
            str(ismember(str,char([160 8192:8202 8239 8287 12288]))) = ' ';
            str = strtrim(str);
            if isempty(str)
                error("ANA:Units:InvalidSyntax", "Expected a numerical value.")
            end
            decimal = '(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)';
            power = '(?:[eE][+-]?[0-9]+|\s*×\s*10[⁺⁻]?[⁰¹²³⁴⁵⁶⁷⁸⁹]+)';
            number = ['[+-]?(?:' decimal power '?|Inf|NaN)'];
            exponent = 0;
            if ismember(str(1),'([')
                if str(1) == '('
                    closing = ')';
                else
                    closing = ']';
                end
                last = find(str == closing,1);
                if isempty(last)
                    error("ANA:Units:InvalidSyntax", "Unclosed numerical array.")
                end

                % Delegate array syntax and numeric conversion to paren2double.
                text = ['(' str(2:last-1) ')'];
                [value,valid] = ana.string.paren2double( ...
                    ana.units.quantity.normalizeNumbers(text));
                if ~valid
                    error("ANA:Units:InvalidSyntax", "Invalid numerical array.")
                end

                % Optional shared exponent after the closing delimiter.
                [~,n] = regexp(str(last+1:end),['^\s*' power],'once');
                if ~isempty(n)
                    exponent = ana.units.quantity.parseExponent(str(last+1:last+n));
                    last = last + n;
                end
            else
                [~,last] = regexp(str,['^' number],'once');
                if isempty(last)
                    error("ANA:Units:InvalidSyntax", "Expected a numerical value.")
                end
                token = char(ana.units.quantity.normalizeNumbers(str(1:last)));
                pos = regexp(token,'[eE][+-]?[0-9]+$','once');
                if isempty(pos)
                    value = str2double(token);
                else
                    exponent = ana.units.quantity.parseExponent(token(pos:end));
                    value = str2double(token(1:pos-1));
                end
            end
            unit = ana.units.unit(strtrim(str(last+1:end)));
        end
    end

    %% OPERATORS
    methods
        function res = uplus(a)
            %UPLUS   Preserve the quantity and its unit.
            res = a;
        end

        function res = uminus(a)
            %UMINUS   Negate values after resolving any offset.
            res = ana.units.quantity.linear(a);
            res.Value = -res.Value;
        end

        function res = plus(a,b)
            %PLUS   Add absolute values and express the sum in the left unit.
            arguments
                a (1,1) ana.units.quantity
                b (1,1) ana.units.quantity
            end
            [res,b] = ana.units.quantity.common(a,b);
            res.Value = res.Value + b.Value;
            if res.Unit ~= a.Unit || res.Exponent ~= a.Exponent
                res = res.as(a.Unit,Exponent=a.Exponent);
            end
        end

        function res = minus(a,b)
            %MINUS   Express differences on a scale without an offset.
            [res,b] = ana.units.quantity.common(a,b);
            res.Value = res.Value - b.Value;
        end

        function res = times(a,b)
            %TIMES   Multiply values element-wise.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value .* b.Value,a.Unit * b.Unit, ...
                Exponent=a.Exponent+b.Exponent);
        end

        function res = mtimes(a,b)
            %MTIMES   Multiply matrices or scale an array.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value * b.Value,a.Unit * b.Unit, ...
                Exponent=a.Exponent+b.Exponent);
        end

        function res = rdivide(a,b)
            %RDIVIDE   Divide values element-wise.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value ./ b.Value,a.Unit / b.Unit, ...
                Exponent=a.Exponent-b.Exponent);
        end

        function res = mrdivide(a,b)
            %MRDIVIDE   Apply matrix right division.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value / b.Value,a.Unit / b.Unit, ...
                Exponent=a.Exponent-b.Exponent);
        end

        function res = ldivide(a,b)
            %LDIVIDE   Divide right by left element-wise.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value .\ b.Value,b.Unit / a.Unit, ...
                Exponent=b.Exponent-a.Exponent);
        end

        function res = mldivide(a,b)
            %MLDIVIDE   Solve a*x = b with unit b/a.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value \ b.Value,b.Unit / a.Unit, ...
                Exponent=b.Exponent-a.Exponent);
        end

        function res = power(a,b)
            %POWER   Raise each value and its unit to one rational power.
            arguments
                a (1,1) ana.units.quantity
                b (1,1) ana.type.rational
            end
            a = ana.units.quantity.linear(a);
            power = a.Exponent * double(b);
            exponent = fix(power);
            value = ana.units.quantity.scale(a.Value .^ double(b),power-exponent);
            res = ana.units.quantity(value,a.Unit ^ b,Exponent=exponent);
        end

        function res = mpower(a,b)
            %MPOWER   Raise a scalar or matrix and its unit to one rational power.
            arguments
                a (1,1) ana.units.quantity
                b (1,1) ana.type.rational
            end
            a = ana.units.quantity.linear(a);
            power = a.Exponent * double(b);
            exponent = fix(power);
            value = ana.units.quantity.scale(a.Value ^ double(b),power-exponent);
            res = ana.units.quantity(value,a.Unit ^ b,Exponent=exponent);
        end

        function res = eq(a,b)
            %EQ   Compare values (==) in a common unit.
            [a,b] = ana.units.quantity.common(a,b);
            res = a.Value == b.Value;
        end

        function res = ne(a,b)
            %NE   Compare values (~=) in a common unit.
            [a,b] = ana.units.quantity.common(a,b);
            res = a.Value ~= b.Value;
        end

        function res = lt(a,b)
            %LT   Compare values (<) in a common unit.
            [a,b] = ana.units.quantity.common(a,b);
            res = a.Value < b.Value;
        end

        function res = le(a,b)
            %LE   Compare values (<=) in a common unit.
            [a,b] = ana.units.quantity.common(a,b);
            res = a.Value <= b.Value;
        end

        function res = gt(a,b)
            %GT   Compare values (>) in a common unit.
            [a,b] = ana.units.quantity.common(a,b);
            res = a.Value > b.Value;
        end

        function res = ge(a,b)
            %GE   Compare values (>=) in a common unit.
            [a,b] = ana.units.quantity.common(a,b);
            res = a.Value >= b.Value;
        end
    end

    methods(Static,Access=private)
        function text = normalizeNumbers(text)
            %NORMALIZENUMBERS   Translate complete Unicode powers to e notation.
            %   Preserve malformed superscript sequences for syntax validation.
            text = char(text);
            [first,last] = regexp(text, ...
                '\s*×\s*10[⁺⁻]?[⁰¹²³⁴⁵⁶⁷⁸⁹]+(?![0-9⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻])');
            for k = numel(first):-1:1
                token = regexprep(string(text(first(k):last(k))),'\s*×\s*10','e');
                token = replace(token, ...
                    ["⁰","¹","²","³","⁴","⁵","⁶","⁷","⁸","⁹","⁺","⁻"], ...
                    ["0","1","2","3","4","5","6","7","8","9","+","-"]);
                text = [text(1:first(k)-1) char(token) text(last(k)+1:end)];
            end
        end

        function res = parseExponent(token)
            %PARSEEXPONENT   Read a validated shared decimal exponent.
            token = char(strtrim(ana.units.quantity.normalizeNumbers(token)));
            res = str2double(token(2:end));
            if ~isfinite(res) || res ~= fix(res)
                error("ANA:Units:InvalidSyntax", "Invalid base-10 exponent.")
            end
        end

        function value = scale(value,exponent)
            %SCALE   Apply a decimal power to numerical mantissas.
            %   Combine powers before scaling. For extreme exponents, use
            %   finite nonzero factors to avoid premature overflow/underflow
            %   (and preserve zero, Inf and NaN). No extended precision.
            exponent = min(max(exponent,-1000),1000);
            while exponent > 308
                value = value .* 1e308;
                exponent = exponent - 308;
            end
            while exponent < -308
                value = value .* 1e-308;
                exponent = exponent + 308;
            end
            if exponent ~= 0
                value = value .* 10^exponent;
            end
        end

        function res = linear(res)
            %LINEAR   Express offset readings in the ANA conversion basis.
            %   ISCOMPATIBLE permits an offset only on a single term of
            %   power one. Use the same conversion path as explicit AS.
            arguments
                res (1,1) ana.units.quantity
            end
            if ~res.Unit.iscompatible()
                error("ANA:Units:IncompatibleUnit", ...
                    "Unit does not support numerical arithmetic.")
            end
            term = res.Unit.Terms;
            if isscalar(term) && term.Governor.offset() ~= 0
                res = res.as(res.Unit.basis(),Exponent=res.Exponent);
            end
        end

        function [a,b] = common(a,b)
            %COMMON   Convert both operands to the left linear unit and exponent.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            if b.Unit ~= a.Unit || b.Exponent ~= a.Exponent
                b = b.as(a.Unit,Exponent=a.Exponent);
            end
        end
    end

    %% PUBLIC
    methods
        function obj = quantity(value,unit,options)
            %QUANTITY   Construct from mantissas, unit and optional exponent.
            %   Text already specifies its unit and shared exponent.
            arguments
                value = []
                unit = []
                options.Exponent (1,1) double {mustBeReal,mustBeFinite,mustBeInteger} = 0
            end

            if ischar(value) || isstring(value)
                if nargin > 1 || options.Exponent ~= 0
                    error("ANA:Units:InvalidArgument", "Text already specifies its unit and exponent.")
                end
                [obj.Value,obj.Unit,obj.Exponent] = ana.units.quantity.parse(value);
            elseif isnumeric(value)
                obj.Value = value;
                obj.Exponent = options.Exponent;
                if isa(unit,'ana.units.unit')
                    obj.Unit = unit;
                elseif ~isempty(unit)
                    obj.Unit = ana.units.unit(unit);
                end
            else
                error("ANA:Units:InvalidArgument", "Expected numeric values or quantity text.")
            end
        end

        function res = as(obj,varargin,options)
            %AS   Convert the entire array to a compatible target unit.
            %   Exponent=E selects the shared target exponent (default zero).
            %   Multiplicative and affine conversions preserve array shape.
            %   All multiplicative powers are combined before scaling.
            arguments
                obj (1,1) ana.units.quantity
            end
            arguments(Repeating)
                varargin
            end

            arguments
                options.Exponent (1,1) double {mustBeReal,mustBeFinite,mustBeInteger} = 0
            end

            [target,scaleLog10,offset] = obj.Unit.as(varargin{:});
            power = (obj.Exponent - options.Exponent) + scaleLog10;
            value = ana.units.quantity.scale(obj.Value,power);
            if offset ~= 0
                value = value + ana.units.quantity.scale(offset,-options.Exponent);
            end
            res = ana.units.quantity(value,target,Exponent=options.Exponent);
        end

        function res = double(obj)
            %DOUBLE   Return the scaled numerical array in its current unit.
            arguments
                obj (1,1) ana.units.quantity
            end
            res = ana.units.quantity.scale(obj.Value,obj.Exponent);
        end

        function res = string(obj,options)
            %STRING   Format scalar or 2-D values with round-trip precision.
            %
            %   ASCII uses an ordinary space; Unicode/HTML use U+202F.
            %   A shared exponent is emitted as e (ASCII), ×10 with superscript
            %   (Unicode), or ×10 with HTML superscript. A scalar mantissa
            %   needing its own e notation is parenthesized to preserve the
            %   distinction between its value and the shared exponent.
            %   N-D arrays and noncanonical empty shapes have no text syntax;
            %   DISP can nevertheless display those shapes.
            %
            arguments
                obj (1,1) ana.units.quantity
                options.Style (1,1) string {mustBeMember(options.Style, ...
                    ["Unicode","ASCII","HTML"])} = ana.default.UnitStyle
                options.Fraction (1,1) logical = false
            end

            value = obj.Value;
            if ~ismatrix(value) || (isempty(value) && ~isequal(size(value),[0 0]))
                error("ANA:Units:InvalidArgument", "Array shape cannot be represented as quantity text.")
            end
            if isempty(value)
                res = "()";
            elseif isscalar(value)
                res = string(sprintf('%.17g',value));
                if contains(res,"e",IgnoreCase=true) || (obj.Exponent ~= 0 && ~isfinite(value))
                    res = "(" + res + ")";
                end
            else
                rows = strings(size(value,1),1);
                for k = 1:size(value,1)
                    rows(k) = strjoin(compose("%.17g",value(k,:)),", ");
                end
                res = "(" + strjoin(rows,"; ") + ")";
            end
            if obj.Exponent ~= 0
                exponent = string(sprintf('%.0f',obj.Exponent));
                switch options.Style
                    case "ASCII"
                        res = res + "e" + exponent;
                    case "Unicode"
                        res = res + "×10" + ana.unicode.superscript(exponent);
                    case "HTML"
                        res = res + "×10<sup>" + exponent + "</sup>";
                end
            end

            unit = string(obj.Unit,Style=options.Style,Fraction=options.Fraction);
            if unit ~= ""
                if options.Style == "ASCII"
                    sep = " ";
                else
                    sep = ana.unicode.symbol.space.narrownonbreaking;
                end
                res = res + sep + unit;
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
