classdef term
    %ana.units.term         Elementary term of a physical unit.
    %
    %   A unit term represents an individual unit symbol together with
    %   its optional prefix and exponent. It describes the physical
    %   dimension, conversion parameters and operation-specific
    %   constraints of the underlying unit.
    %
    %   Term exponents are rational numbers (ana.type.rational), not
    %   restricted to integers. This supports scientific notation such as
    %   √Hz and m^(2/3), subject to the precision limits of the rational type.
    %
    %   ANA notation is intended for both human use and machine parsing.
    %   Unicode and ASCII are serialization formats; HTML is for display.
    %   The default format is ana.default.UnitStyle. Unit definitions and
    %   conventional symbols follow SI where applicable; serialization
    %   uses ANA-specific notation rather than strict SI or UCUM syntax.
    %
    %   Reference: https://doi.org/10.59161/AUEZ1291 (SI Brochure)
    %
    %   See also ana.units.dimension, ana.units.prefix, ana.units.si.terms.
    %

    %% PROPERTIES
    properties (SetAccess = protected)
        Prefix (1,1) ana.units.prefix = ana.units.prefix()
        Name (1,1) string = ""
        Exponent (1,1) ana.type.rational = ana.type.rational(1,1)
    end

    properties (SetAccess = protected)
        Dimension (1,1) ana.units.dimension = ana.units.dimension()

        Factor (1,1) double = 1
        Offset (1,1) double = 0

        SI (1,1) ana.units.si.type = 0
    end

    properties (SetAccess = immutable, GetAccess = private)
        Validate_ (1,1) function_handle = @(varargin) deal(true, []);
    end

    %% STATIC
    methods (Static)
        function [res,len] = parse(str,options)
            %PARSE      Parse an elementary unit term.
            %
            %   Match the longest case-sensitive unit suffix for which the
            %   entire remaining prefix is recognized. Unlike UCUM, a
            %   complete unit symbol takes precedence over a prefixed one.
            %   Exponents may be signed ASCII integers (^n), parenthesized
            %   fractions (^(n/d)), or Unicode superscript integers.
            %   A leading square root halves the exponent.
            %   LEN is the number of characters consumed; invalid terms
            %   return [] and zero length. Compound-unit interpretation is
            %   left to the caller.
            %
            arguments
                str (1,:) char
                options.Exponent (1,1) ana.type.rational = ana.type.rational(1,1)
            end

            res = [];
            len = 0;
            if isempty(str)
                return
            end

            % 1. Square root.
            startpos = 1;
            exponent = options.Exponent;
            if str(1) == '√'
                exponent = exponent / 2;
                startpos = 2;
            end

            % 2. Locate the end of the prefix and unit symbol.
            superscripts = '⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺';
            tail = str(startpos:end);
            stop = find(ismember(tail,[superscripts '^*/·⋅×()']) | ...
                isstrprop(tail,'wspace'),1);
            if isempty(stop)
                endpos = numel(str);
            else
                endpos = startpos + stop - 2;
            end
            if endpos < startpos
                return
            end

            % 3. Match unit suffixes in decreasing order of length.
            [catalog,lengths,indexes] = ana.units.si.terms();
            names = [catalog.Name];
            for curlen = reshape(unique(lengths(lengths <= endpos-startpos+1),'stable'),1,[])
                % Visit each fitting symbol length once, longest first;
                % reshape ensures scalar iteration regardless of input shape.
                sel = indexes(lengths == curlen);
                pos = endpos-curlen+1;
                idx = find(names(sel) == string(str(pos:endpos)),1);
                if isempty(idx)
                    continue
                end

                % Accept only a prefix that consumes the entire remainder.
                part = str(startpos:pos-1);
                if isempty(part)
                    pre = ana.units.prefix();
                else
                    [pre,n] = ana.units.prefix.parse(string(part));
                    if isempty(pre) || n ~= numel(part)
                        continue
                    end
                end

                res = catalog(sel(idx));
                res.Prefix = pre;
                break
            end

            if isempty(res)
                return
            end

            % 4. Optional exponent.
            if endpos < numel(str)
                part = str(endpos+1:end);
                if part(1) == '^'
                    [value,n] = ana.units.term.parseAsciiExponent(part);
                elseif ismember(part(1),superscripts)
                    [value,n] = ana.units.term.parseUnicodeExponent(part);
                else
                    value = ana.type.rational(1,1);
                    n = 0;
                end
                if isempty(value)
                    res = [];
                    return
                end
                exponent = exponent * value;
                endpos = endpos + n;
            end

            res.Exponent = exponent;
            len = endpos;
        end
    end

    methods(Static,Access=private)
        function [res,len] = parseAsciiExponent(str)
            %PARSEASCIIEXPONENT   Consume ^n or ^(n/d).
            res = [];
            len = 0;
            if numel(str) > 1 && str(2) == '('
                [token,last] = regexp(str, ...
                    '^\^\(([+-]?[0-9]+)/([+-]?[0-9]+)\)', ...
                    'tokens','end','once');
                if isempty(token)
                    return
                end
                num = str2double(token{1});
                den = str2double(token{2});
            else
                [token,last] = regexp(str,'^\^([+-]?[0-9]+)', ...
                    'tokens','end','once');
                if isempty(token)
                    return
                end
                num = str2double(token{1});
                den = 1;
            end
            if ~isfinite(num) || ~isfinite(den) || den == 0
                return
            end
            res = ana.type.rational(num,den);
            len = last;
        end

        function [res,len] = parseUnicodeExponent(str)
            %PARSEUNICODEEXPONENT   Consume a signed superscript integer.
            res = [];
            len = 0;
            [valid,idx] = ismember(str,'⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺');
            stop = find(~valid,1);
            if isempty(stop)
                stop = numel(str)+1;
            end
            ascii = '0123456789-+';
            part = ascii(idx(1:stop-1));
            if isempty(regexp(part,'^[+-]?[0-9]+$','once'))
                return
            end
            num = str2double(part);
            if ~isfinite(num)
                return
            end
            res = ana.type.rational(num,1);
            len = numel(part);
        end
    end

    %% PUBLIC
    methods
        function obj = term(options)
            %TERM       Construct an instance of this class
            %
            %   Detailed explanation goes here
            %
            arguments
                options.Prefix (1,1) ana.units.prefix = ana.units.prefix()
                options.Name (1,1) string = ""
                options.Dimension (1,1) ana.units.dimension 
                options.Exponent (1,1) ana.type.rational = ana.type.rational(1,1)
                options.Factor (1,1) double = 1
                options.Offset (1,1) double = 0
                options.SI (1,1) ana.units.si.type = 0                
            end

            obj.Prefix = options.Prefix;
            obj.Name = options.Name;
            obj.Exponent = options.Exponent;

            obj.Dimension = options.Dimension;
            obj.Factor = options.Factor;
            obj.Offset = options.Offset;
            obj.SI = options.SI;
        end

        function res = isidentity(obj)
            %ISIDENTITY    True if conversion to the coherent unit
            %              is an identity transformation.
            %
            res = (obj.Factor == 1) && (obj.Offset == 0);
        end        

        function [valid, result] = validate(obj1, operation, obj2)
            %VALIDATE    Validate an operation involving this unit term.
            %
            % ...
            %
            arguments
                obj1 (1,1) ana.units.term
                operation (1,1) string
                obj2 = []
            end

            % FIXME
            [valid, result] = obj1.Validate_(obj1, operation, obj2);
            if valid && isempty(result)
                valid = obj1.isidentity();
            end
        end

        function res = string(obj,options)
            %STRING     Convert a unit term to its string representation.
            %
            %   Format selects "Unicode", "ASCII", or "HTML".
            %   Unicode and ASCII are suitable for serialization; HTML
            %   is intended for display only. Unicode uses superscripts
            %   and square roots where possible, falling back to ASCII
            %   exponent notation for other rational exponents. ASCII
            %   uses catalog aliases for non-ASCII symbols. Neither format
            %   uses UCUM exponent syntax. The intended round trip preserves
            %   unit semantics, not necessarily the original symbol spelling.
            %
            arguments
                obj (1,1) ana.units.term
                options.Format (1,1) string {mustBeMember(options.Format, ...
                    ["Unicode","ASCII","HTML"])} = ana.default.UnitStyle
                options.NoPrefix_ (1,1) logical = false
            end

            res = obj.Name;
            if options.Format == "ASCII"
                % Use catalog aliases for non-ASCII unit symbols.
                symbols = ["Ω","°C","°","′","″","Å","‰"];
                aliases = ["Ohm","Cel","deg","arcmin","arcsec","Angstrom","permille"];
                idx = find(symbols == res,1);
                if ~isempty(idx)
                    res = aliases(idx);
                end
            end
            if ~options.NoPrefix_
                res = string(obj.Prefix,Unicode=options.Format ~= "ASCII") + res;
            end

            if obj.Exponent == 1
                return
            end

            switch options.Format
                case "HTML"
                    res = res + "<sup>" + string(obj.Exponent) + "</sup>";
                    return
                case "Unicode"
                    if obj.Exponent.isintegral()
                        res = res + ana.unicode.superscript(obj.Exponent.Numerator);
                        return
                    elseif obj.Exponent.Denominator == 2
                        res = "√" + res;
                        if obj.Exponent.Numerator ~= 1
                            res = res + ana.unicode.superscript(obj.Exponent.Numerator);
                        end
                        return
                    end
            end

            % ASCII exponent notation also covers Unicode fractions for
            % which there is no dedicated superscript representation.
            if obj.Exponent.isintegral()
                res = res + "^" + string(obj.Exponent);
            else
                res = res + "^(" + string(obj.Exponent) + ")";
            end
        end
    end
end
