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
            %   Only multiplicative conversions are currently supported.
            arguments
                obj (1,1) ana.units.quantity
            end
            arguments(Repeating)
                varargin
            end

            % Resolve the target without converting any stored values.
            if isscalar(varargin) && isa(varargin{1},'ana.units.unit')
                target = varargin{1};
            else
                target = ana.units.unit(varargin{:});
            end
            if ~isscalar(target)
                error("ANA:Units:InvalidArgument", "Expected a scalar target unit.")
            end
            if isequal(obj.Unit.Terms,target.Terms)
                res = ana.units.quantity(obj.Value,target);
                return
            end
            % Reject transformations that the current unit.as cannot perform.
            for term = [obj.Unit.Terms target.Terms]
                gov = term.Governor;
                if ~gov.iscompatible() || ...
                        (isa(gov,'ana.units.governors.affine') && gov.B ~= 0)
                    error("ANA:Units:IncompatibleUnit", ...
                        "Only multiplicative unit conversions are currently supported.")
                end
            end
            [target,scaleLog10] = obj.Unit.as(target);
            res = ana.units.quantity(obj.Value .* 10^scaleLog10,target);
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
