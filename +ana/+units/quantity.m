classdef quantity
    %ana.units.quantity   Real numerical array associated with one unit.
    %
    %   Values retain their original scale and array shape. Conversion is
    %   explicit. Text accepts scalar numbers and bracketed 2-D arrays
    %   with a common optional unit. No MATLAB expressions are evaluated.
    %   See also ana.units.unit.

    %% PROPERTIES
    properties
        Value double {mustBeReal} = []
        Unit (1,1) ana.units.unit = ana.units.unit()
    end

    %% MATLAB
    methods(Hidden)
        function disp(obj)
            fprintf("    %s\n", string(obj));
        end

        function display(obj) %#ok<DISPLAY>
            ana.type.display(obj, inputname(1));
        end
    end

    %% PARSER
    methods(Static)
        function [value,unit] = parse(str)
            %PARSE   Read a complete scalar or rectangular numeric array and unit.
            %   Columns are separated by spaces or commas, rows by semicolons.
            %   Decimal/scientific notation, signed Inf and NaN are accepted.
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
            number = '[+-]?(?:(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?|Inf|NaN)';
            if str(1) == '['
                last = find(str == ']',1);
                if isempty(last)
                    error("ANA:Units:InvalidSyntax", "Unclosed numerical array.")
                end
                body = strtrim(str(2:last-1));
                value = [];
                if ~isempty(body)
                    rows = regexp(body,';','split');
                    rowPattern = ['^' number '(?:(?:\s*,\s*|\s+)' number ')*$'];
                    for k = 1:numel(rows)
                        row = strtrim(rows{k});
                        if isempty(regexp(row,rowPattern,'once'))
                            error("ANA:Units:InvalidSyntax", "Invalid numerical array row.")
                        end
                        values = str2double(regexp(row,number,'match'));
                        if k == 1
                            value = zeros(numel(rows),numel(values));
                        elseif numel(values) ~= size(value,2)
                            error("ANA:Units:InvalidSyntax", "Numerical array must be rectangular.")
                        end
                        value(k,:) = values;
                    end
                end
            else
                [~,last] = regexp(str,['^' number],'once');
                if isempty(last)
                    error("ANA:Units:InvalidSyntax", "Expected a numerical value.")
                end
                value = str2double(str(1:last));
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
            if res.Unit ~= a.Unit
                res = res.as(a.Unit);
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
            res = ana.units.quantity(a.Value .* b.Value,a.Unit * b.Unit);
        end

        function res = mtimes(a,b)
            %MTIMES   Multiply matrices or scale an array.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value * b.Value,a.Unit * b.Unit);
        end

        function res = rdivide(a,b)
            %RDIVIDE   Divide values element-wise.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value ./ b.Value,a.Unit / b.Unit);
        end

        function res = mrdivide(a,b)
            %MRDIVIDE   Apply matrix right division.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value / b.Value,a.Unit / b.Unit);
        end

        function res = ldivide(a,b)
            %LDIVIDE   Divide right by left element-wise.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value .\ b.Value,b.Unit / a.Unit);
        end

        function res = mldivide(a,b)
            %MLDIVIDE   Solve a*x = b with unit b/a.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            res = ana.units.quantity(a.Value \ b.Value,b.Unit / a.Unit);
        end

        function res = power(a,b)
            %POWER   Raise each value and its unit to one rational power.
            arguments
                a (1,1) ana.units.quantity
                b (1,1) ana.type.rational
            end
            a = ana.units.quantity.linear(a);
            res = ana.units.quantity(a.Value .^ double(b),a.Unit ^ b);
        end

        function res = mpower(a,b)
            %MPOWER   Raise a scalar or matrix and its unit to one rational power.
            arguments
                a (1,1) ana.units.quantity
                b (1,1) ana.type.rational
            end
            a = ana.units.quantity.linear(a);
            res = ana.units.quantity(a.Value ^ double(b),a.Unit ^ b);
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
        function res = linear(res)
            %LINEAR   Express offset readings in the ANA conversion basis.
            %   ISCOMPATIBLE permits an offset only on a single term of
            %   power one. Apply its prefix before the governor transformation.
            arguments
                res (1,1) ana.units.quantity
            end
            if ~res.Unit.iscompatible()
                error("ANA:Units:IncompatibleUnit", ...
                    "Unit does not support numerical arithmetic.")
            end
            term = res.Unit.Terms;
            if isscalar(term) && term.Governor.offset() ~= 0
                res.Value = term.Governor.forward(res.Value .* double(term.Prefix));

                % Match the order of ana.units.dimension.Dim.
                import ana.units.unit
                basis = [unit.m unit.s unit.g unit.rad unit.K unit.C unit.cd];
                powers = term.Dimension.Dim;
                res.Unit = unit.one;
                for k = find(powers ~= 0)
                    res.Unit = res.Unit * (basis(k) ^ powers(k));
                end
            end
        end

        function [a,b] = common(a,b)
            %COMMON   Convert both operands to the left unit's linear scale.
            a = ana.units.quantity.linear(a);
            b = ana.units.quantity.linear(b);
            if b.Unit ~= a.Unit
                b = b.as(a.Unit);
            end
        end
    end

    %% PUBLIC
    methods
        function obj = quantity(value,unit)
            %QUANTITY   Construct from numeric values or a complete expression.
            arguments
                value = []
                unit = []
            end

            if ischar(value) || isstring(value)
                if nargin > 1
                    error("ANA:Units:InvalidArgument", "Text already specifies the unit.")
                end
                [obj.Value,obj.Unit] = ana.units.quantity.parse(value);
            elseif isnumeric(value)
                obj.Value = value;
                if isa(unit,'ana.units.unit')
                    obj.Unit = unit;
                elseif ~isempty(unit)
                    obj.Unit = ana.units.unit(unit);
                end
            else
                error("ANA:Units:InvalidArgument", "Expected numeric values or quantity text.")
            end
        end

        function res = as(obj,varargin)
            %AS   Convert the entire array to a compatible target unit.
            %   Multiplicative and affine conversions preserve array shape.
            arguments
                obj (1,1) ana.units.quantity
            end
            arguments(Repeating)
                varargin
            end

            [target,scaleLog10,offset] = obj.Unit.as(varargin{:});
            value = obj.Value .* 10^scaleLog10;
            if offset ~= 0
                value = value + offset;
            end
            res = ana.units.quantity(value,target);
        end

        function res = double(obj)
            %DOUBLE     Get value.
            arguments
                obj (1,1) ana.units.quantity
            end
            res = obj.Value;
        end

        function res = string(obj,options)
            %STRING   Format scalar or 2-D values with round-trip precision.
            %   ASCII uses an ordinary space; Unicode/HTML use U+202F.
            %   N-D arrays and noncanonical empty shapes have no text syntax.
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
                res = "[]";
            elseif isscalar(value)
                res = string(sprintf('%.17g',value));
            else
                rows = strings(size(value,1),1);
                for k = 1:size(value,1)
                    rows(k) = strjoin(compose("%.17g",value(k,:))," ");
                end
                res = "[" + strjoin(rows,"; ") + "]";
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
