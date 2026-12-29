classdef unit
    %ana.units.unit     Compound physical unit.
    %
    %   Store an ordered sequence of elementary terms, independently of
    %   numerical values. Parsing preserves term order and repetitions;
    %   arithmetic combines like terms. Parentheses and division are
    %   represented by distributing their powers over the stored terms.
    %   Equality compares reduced symbolic products, not dimensions or
    %   conversion factors. COMPATIBLE compares dimensions; ISCOMPATIBLE
    %   checks whether numerical conversion is defined for the expression.
    %   BASIS returns the equivalent product of ANA basis units (without
    %   converting values). AS computes a source-to-target scale and offset.
    %   Predefined constants include one, m, s, kg, g, rad, K, C and cd.
    %
    %   See also ana.units.term, ana.units.quantity.
    %

    properties(Constant)
        one = ana.units.unit()
        m = ana.units.unit("m")
        s = ana.units.unit("s")
        kg = ana.units.unit("kg")
        g = ana.units.unit("g")
        rad = ana.units.unit("rad")
        K = ana.units.unit("K")
        C = ana.units.unit("C")
        cd = ana.units.unit("cd")
    end

    %% PROPERTIES
    properties (SetAccess = protected)
        Terms (1,:) ana.units.term = ana.units.term.empty(1,0)
    end

    properties (Dependent, SetAccess = private)
        Dimension % Combined dimensional exponents.
        ScaleLog10 % Base-10 logarithm of the combined multiplicative scale.
    end

    methods
        function res = get.Dimension(obj)
            %GET.DIMENSION   Combine the dimensional powers of all terms.
            res = ana.units.dimension();

            for term = obj.Terms
                res = res * (term.Dimension ^ term.Exponent);
            end
        end

        function res = get.ScaleLog10(obj)
            %GET.SCALELOG10   Combine prefix and governor scaling powers.
            %   The logarithm describes only the multiplicative part.
            %   Use AS for conversion, including offsets and compatibility.
            decimal = 0;
            binary = 0;
            for term = obj.Terms
                power = double(term.Exponent);
                exponent = power * term.Prefix.Exponent;
                % Governor scales are always expressed in base 10 here.
                decimal = decimal + power * log10(term.Governor.scale());
                if term.Prefix.isbase(2)
                    binary = binary + exponent;
                else
                    decimal = decimal + exponent;
                end
            end

            % Combine each base separately before converting to base 10.
            res = decimal + binary * log10(2);
        end
    end

    %% PARSER
    methods(Static)
        function [terms,len] = parse(str)
            %PARSE   Parse a complete unit expression into ordered terms.
            %
            %   Accept explicit multiplication (*, ·, ⋅, ×), whitespace,
            %   division, nested parentheses and rational powers of terms
            %   or groups. Multiplication and division associate left to
            %   right; use parentheses for a compound denominator.
            %   A leading square root applies to the following term or group.
            %   LEN is the number of characters consumed, including leading
            %   and trailing whitespace. Invalid input returns no terms and
            %   LEN=0; empty or whitespace-only input denotes an empty unit.
            %   This method checks syntax, not governor-specific semantics.
            arguments
                str (1,:) char
            end

            terms = ana.units.term.empty(1,0);
            len = 0;
            spaces = ana.units.unit.whitespace(str);
            pos = ana.units.unit.skipWhitespace(spaces,1);
            if pos > numel(str)
                len = numel(str);
                return
            end

            [parts,pos,valid] = ana.units.unit.parseProduct(str,spaces,pos);
            if valid && pos > numel(str)
                terms = parts;
                len = numel(str);
            end
        end

        function res = compatible(a,b)
            %COMPATIBLE   Test dimensional compatibility of two units.
            %   Does not check their governors or numerical convertibility.
            arguments
                a (1,1) ana.units.unit
                b (1,1) ana.units.unit
            end

            res = (a.Dimension == b.Dimension);
        end        
    end

    %% OPERATORS
    methods
        function res = eq(a,b)
            %EQ   Compare products independently of term order, without conversion.
            arguments
                a (1,1) ana.units.unit
                b (1,1) ana.units.unit
            end

            left = ana.units.unit.collect(a.Terms);
            right = ana.units.unit.collect(b.Terms);
            res = numel(left) == numel(right);
            if ~res
                return
            end
            for term = left
                if ~any(arrayfun(@(other) isequal(term,other),right))
                    res = false;
                    return
                end
            end
        end

        function res = ne(a,b)
            %NE   True when the units have different reduced products.
            res = ~(a == b);
        end

        function res = mtimes(a,b)
            %MTIMES   Multiply units, adding the exponents of like terms.
            arguments
                a (1,1) ana.units.unit
                b (1,1) ana.units.unit
            end

            res = ana.units.unit(ana.units.unit.collect([a.Terms b.Terms]));
        end

        function res = mrdivide(a,b)
            %MRDIVIDE   Multiply by the reciprocal of the divisor.
            arguments
                a (1,1) ana.units.unit
                b (1,1) ana.units.unit
            end

            res = a * (b ^ -1);
        end

        function res = mpower(a,b)
            %MPOWER   Scale the exponents of a unit by a rational power.
            arguments
                a (1,1) ana.units.unit
                b (1,1) ana.type.rational
            end

            res = ana.units.unit(ana.units.unit.collect(a.Terms,b));
        end
    end

    methods(Static,Access=private)
        function res = whitespace(str)
            %WHITESPACE   Recognize ASCII and common typographic separators.
            res = isstrprop(str,'wspace') | ...
                ismember(str,char([160 8192:8202 8239 8287 12288]));
        end

        function pos = skipWhitespace(spaces,pos)
            %SKIPWHITESPACE   Advance past consecutive whitespace.
            while pos <= numel(spaces) && spaces(pos)
                pos = pos + 1;
            end
        end

        function [terms,pos,valid] = parseProduct(str,spaces,pos)
            %PARSEPRODUCT   Read factors up to a closing parenthesis or end.
            terms = ana.units.term.empty(1,0);
            valid = false;
            exponent = ana.type.rational(1);
            N = numel(str);
            while pos <= N
                [part,pos,ok] = ana.units.unit.parseFactor(str,spaces,pos);
                if ~ok
                    return
                end
                terms = [terms ana.units.unit.applyPower(part,exponent)];

                next = ana.units.unit.skipWhitespace(spaces,pos);
                if next > N || str(next) == ')'
                    pos = next;
                    valid = true;
                    return
                end

                % Explicit operators take precedence over surrounding spaces.
                exponent = ana.type.rational(1);
                if str(next) == '/'
                    exponent = -exponent;
                    pos = next + 1;
                elseif ismember(str(next),'*·⋅×')
                    pos = next + 1;
                elseif next > pos
                    pos = next; % Whitespace itself denotes multiplication.
                else
                    return
                end
                pos = ana.units.unit.skipWhitespace(spaces,pos);
            end
        end

        function [terms,pos,valid] = parseFactor(str,spaces,pos)
            %PARSEFACTOR   Read one term or a parenthesized expression.
            terms = ana.units.term.empty(1,0);
            valid = false;
            N = numel(str);
            if pos > N
                return
            end

            % A radical before a group applies to all of its terms.
            root = str(pos) == '√' && pos < N && str(pos+1) == '(';
            if root
                pos = pos + 1;
            end
            if str(pos) ~= '('
                [term,n] = ana.units.term.parse(str(pos:end));
                if n > 0
                    terms = term;
                    pos = pos + n;
                    valid = true;
                end
                return
            end

            pos = ana.units.unit.skipWhitespace(spaces,pos+1);
            [parts,pos,ok] = ana.units.unit.parseProduct(str,spaces,pos);
            if ~ok || pos > N || str(pos) ~= ')'
                return
            end
            pos = pos + 1;
            [power,n] = ana.units.term.parseExponent(str(pos:end));
            if isempty(power)
                return
            end
            if root
                power = power / 2;
            end
            terms = ana.units.unit.applyPower(parts,power);
            pos = pos + n;
            valid = true;
        end

        function terms = applyPower(terms,power)
            %APPLYPOWER   Scale exponents without collecting or reordering terms.
            if power == 1
                return
            end
            for k = 1:numel(terms)
                term = terms(k);
                terms(k) = ana.units.term(Name=term.Name,Prefix=term.Prefix, ...
                    Dimension=term.Dimension,Governor=term.Governor, ...
                    Exponent=term.Exponent*power);
            end
        end

        function res = formatProduct(terms,style,mul)
            %FORMATPRODUCT   Format terms in their stored order.
            parts = strings(1,numel(terms));
            for k = 1:numel(terms)
                parts(k) = string(terms(k),Style=style);
            end
            res = join(parts,mul);
            if isempty(terms)
                res = "";
            end
        end

        function res = collect(terms,power)
            %COLLECT   Combine like terms in first-occurrence order.
            %   Omit blank terms, the catalog identity and zero powers. Preserve
            %   distinct prefixes and definitions even for the same symbol.
            arguments
                terms (1,:) ana.units.term
                power (1,1) ana.type.rational = ana.type.rational(1,1)
            end

            res = ana.units.term.empty(1,0);
            blank = ana.units.term();
            for term = terms
                if isequal(term,blank) || (term.Name == "1" && ...
                        isequal(term.Prefix,ana.units.prefix()) && ...
                        term.Dimension.isdimensionless() && ...
                        isequal(term.Governor,ana.units.governor(SI=ana.units.si.type.Derived)))
                    continue
                end
                exponent = term.Exponent;
                if nargin == 2
                    exponent = exponent * power;
                end
                k = 1;
                while k <= numel(res)
                    other = res(k);
                    if term.Name == other.Name && isequal(term.Prefix,other.Prefix) && ...
                            term.Dimension == other.Dimension && isequal(term.Governor,other.Governor)
                        exponent = exponent + other.Exponent;
                        break
                    end
                    k = k + 1;
                end
                if exponent == term.Exponent
                    res(k) = term;
                else
                    res(k) = ana.units.term(Name=term.Name,Prefix=term.Prefix, ...
                        Dimension=term.Dimension,Governor=term.Governor,Exponent=exponent);
                end
            end
            if ~isempty(res)
                res = res([res.Exponent] ~= 0);
            end
        end
    end
    
    %% PUBLIC
    methods
        function obj = unit(varargin)
            %UNIT   Construct a unit from text or elementary terms.
            %   Reject malformed text rather than retain a partial parse.
            %
            % Syntax:
            %   obj = unit()
            %   obj = unit("<unit>")
            %   obj = unit([...terms...])
            %   obj = unit(terms,...)
            %
            arguments(Repeating)
                varargin
            end

            if nargin == 0
                obj.Terms = ana.units.term.empty(1,0);
            elseif nargin == 1
                term = varargin{1};
                if ischar(term) || isstring(term)
                    if isstring(term) && (~isscalar(term) || ismissing(term))
                        error("ANA:Units:InvalidArgument", "Expected a scalar unit string.")
                    end
                    [parts,len] = obj.parse(term);
                    if len ~= numel(char(term))
                        error("ANA:Units:InvalidSyntax", "Invalid unit expression: %s", term)
                    end
                    obj.Terms = parts;
                elseif isa(term, 'ana.units.term')
                    obj.Terms = term;
                else
                    error("ANA:Units:InvalidArgument", "Argument must be a string or ana.units.term.")
                end
            else
                obj.Terms = [varargin{:}];
            end
        end

        function res = string(obj,options)
            %STRING   Format a compound unit in Unicode, ASCII or HTML.
            %   Default output retains the stored sequence and signed powers.
            %   Fraction=true groups negative powers into a denominator;
            %   this can change term order. Empty units return empty text.
            %
            arguments
                obj (1,1) ana.units.unit
                options.Style (1,1) string {mustBeMember(options.Style, ...
                    ["Unicode","ASCII","HTML"])} = ana.default.UnitStyle
                options.Fraction (1,1) logical = false
            end
            %TODO: When "LaTeX" is implemented, the Exponent in quantity should move here, so that 
            %      the unit can be used for figures.

            if options.Style == "ASCII"
                mul = "*";
            else
                mul = "·";
            end

            terms = obj.Terms;
            if ~isempty(terms)
                terms = terms([terms.Name] ~= "");
            end
            if ~options.Fraction || isempty(terms)
                res = ana.units.unit.formatProduct(terms,options.Style,mul);
                return
            end

            negative = [terms.Exponent] < 0;
            numerator = ana.units.unit.formatProduct(terms(~negative),options.Style,mul);
            if ~any(negative)
                res = numerator;
                return
            end
            if numerator == ""
                numerator = "1";
            end
            denominator = ana.units.unit.applyPower(terms(negative),ana.type.rational(-1));
            den = ana.units.unit.formatProduct(denominator,options.Style,mul);
            if numel(denominator) > 1
                den = "(" + den + ")";
            end
            res = numerator + "/" + den;
        end

        function res = basis(obj)
            %BASIS   Express the dimension in the ANA conversion basis.
            %   Return a product of m, s, g, rad, K, C and cd in that order.
            %   Dimensionless units return unit.one. This is purely symbolic:
            %   the original prefix, scale, offset and governor are not applied.
            %   Even opaque units have a basis; AS checks convertibility.
            arguments
                obj (1,1) ana.units.unit
            end

            import ana.units.unit
            units = [unit.m unit.s unit.g unit.rad unit.K unit.C unit.cd];
            powers = obj.Dimension.Dim;
            res = unit.one;
            for k = find(powers ~= 0)
                res = res * (units(k) ^ powers(k));
            end
        end

        function res = iscompatible(obj)
            %ISCOMPATIBLE   Test whether numerical conversion is defined.
            %   All term governors must support conversion. A nonzero
            %   offset is allowed only for a standalone term at exponent one.
            %   Prefix scaling precedes the governor's affine transformation.
            %   See COMPATIBLE for dimensional compatibility with a target.
            arguments
                obj (1,1) ana.units.unit
            end

            res = false;
            for term = obj.Terms
                governor = term.Governor;
                if ~governor.iscompatible()
                    return
                end
                if governor.offset() ~= 0 && ...
                        (numel(obj.Terms) ~= 1 || term.Exponent ~= 1)
                    return
                end
            end
            res = true;
        end

        function [other,scaleLog10,offset] = as(obj,varargin)
            %AS   Determine the conversion to a compatible target unit.
            %
            %   [OTHER,SCALELOG10,OFFSET] = AS(OBJ,TARGET) accepts a unit
            %   object or the arguments of the unit constructor. Convert
            %   values using value .* 10^SCALELOG10 + OFFSET.
            %   OFFSET is expressed in target units and is zero for purely
            %   multiplicative conversions. Both units must support numerical
            %   conversion and have equal dimensions.
            arguments
                obj (1,1) ana.units.unit
            end
            arguments(Repeating)
                varargin
            end

            if numel(varargin) == 1 && isa(varargin{1},'ana.units.unit')
                other = varargin{1};
                mustBeScalarOrEmpty(other)
                if isempty(other)
                    error("ANA:Units:InvalidArgument", "Expected a scalar target unit.")
                end
            else
                other = ana.units.unit(varargin{:});
            end
            if ~ana.units.unit.compatible(obj,other)
                error("ANA:Units:IncompatibleUnits", ...
                    "Source and target units have different dimensions.")
            end

            if ~obj.iscompatible() || ~other.iscompatible()
                error("ANA:Units:IncompatibleUnit", ...
                    "Source or target unit does not support numerical conversion.")
            end

            % Combine the two affine transformations before applying them.
            targetScaleLog10 = other.ScaleLog10;
            scaleLog10 = obj.ScaleLog10 - targetScaleLog10;
            offset = obj.offset() - other.offset();
            if offset ~= 0
                offset = offset * 10^(-targetScaleLog10);
            end
        end
    end

    methods(Access=private)
        function res = offset(obj)
            %OFFSET   Displacement in the ANA basis for a compatible unit.
            res = 0;
            if isscalar(obj.Terms)
                res = obj.Terms.Governor.offset();
            end
        end
    end
end
