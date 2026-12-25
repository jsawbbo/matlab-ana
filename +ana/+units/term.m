classdef term
    %ana.units.term         Elementary term of a physical unit.
    %
    %   A unit term represents an individual unit symbol together with
    %   its optional prefix and exponent. It describes the physical
    %   dimension, conversion parameters and operation-specific
    %   constraints of the underlying unit.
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
            %PARSE      Parse a string into a term.
            %
            %   ASCII exponents are signed integers (^n) or parenthesized
            %   fractions (^(n/d)). LEN is the number of characters consumed.
            %   An invalid ASCII exponent returns [] and zero length.
            %
            arguments
                str (1,:) char
                options.Exponent (1,1) ana.type.rational = ana.type.rational(1,1)
            end

            res = [];

            startpos = 1;
            len = numel(str);

            % 1. square root
            exponent = options.Exponent;
            if extract(str,1) == "√"
                exponent = exponent / 2;
                startpos = 2;
            end

            % 2. find end of prefix+name
            endpos = startpos;
            if endpos > len
                len = 0;
                return
            end

            while endpos < len
                if contains("⁻¹²³⁴⁵⁶⁷⁸⁹^", str(endpos+1))
                    break
                end

                endpos = endpos + 1;
            end

            % 3. term 
            [catalog,lengths,indexes] = ana.units.si.terms();
            names = [catalog.Name];

            Nindexes = numel(catalog);

            idxpos = [1,find([0, diff(lengths)] ~= 0),Nindexes+1];
            Nidxpos = numel(idxpos)-1;

            for k = 1:Nidxpos
                curlen = lengths(idxpos(k));
                if curlen > (endpos-startpos+1)
                    continue;
                end

                part = str(endpos-curlen+1:endpos);
                sel = indexes(idxpos(k):idxpos(k+1)-1);

                %TODO: check with UCUM spec how to treat CASEI
                idx = find(names(sel) == part);

                if ~isempty(idx)
                    res = catalog(sel(idx));
                    break;
                end
            end

            if isempty(res)
                len = 0;
                return
            end
             
            % 4 exponent
            if endpos < len
                part = str(endpos+1:len);
                if part(1) == '^' 
                    % ASCII 
                    if numel(part) > 1 && part(2) == '('
                        [token,last] = regexp(part, ...
                            '^\^\(([+-]?[0-9]+)/([+-]?[0-9]+)\)', ...
                            'tokens','end','once');
                        if isempty(token)
                            res = [];
                            len = 0;
                            return
                        end
                        num = str2double(token{1});
                        den = str2double(token{2});
                    else
                        [token,last] = regexp(part, ...
                            '^\^([+-]?[0-9]+)', ...
                            'tokens','end','once');
                        if isempty(token)
                            res = [];
                            len = 0;
                            return
                        end
                        num = str2double(token{1});
                        den = 1;
                    end

                    if ~isfinite(num) || ~isfinite(den) || den == 0
                        res = [];
                        len = 0;
                        return
                    end
                    exponent = exponent * ana.type.rational(num,den);
                    endpos = endpos + last;
                else
                    % UNICODE
                    [valid,idx] = ismember(part,'⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺');
                    ascii = '0123456789-+';
                    part = ascii(idx(valid));

                    [val,count,~,nextidx] = sscanf(part,'%d',1);
                    if count > 0
                        exponent = exponent * val;
                        endpos = endpos + nextidx - 1;
                    end
                end
            end

            % finally
            res.Exponent = exponent;
            len = endpos;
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
            %STRING     Convert to string representation
            %
            arguments
                obj (1,1) ana.units.term
                options.Unicode (1,1) logical = ana.default.Unicode
                options.HTML (1,1) logical = false
                options.NoPrefix_ (1,1) logical = false
            end

            if options.NoPrefix_
                res = obj.Name;
            else
                res = string(obj.Prefix,Unicode=options.Unicode) + obj.Name;
            end
            
            if obj.Exponent ~= 1
                if options.Unicode
                    if obj.Exponent.isintegral()
                        res = res + ana.unicode.superscript(obj.Exponent.Numerator);
                    elseif obj.Exponent.Denominator == 2
                        res = "√" + res;
                        if obj.Exponent.Numerator ~= 1
                            res = res + ana.unicode.superscript(obj.Exponent.Numerator);
                        end
                    elseif options.HTML
                        res = string(obj.Prefix,Unicode=true) + string(obj,Unicode=false,HTML=true);
                    else    
                        res = string(obj,Unicode=false);
                    end
                else
                    if options.HTML
                        res = res + "<sup>" + string(obj.Exponent) + "</sup>";
                    else
                        if obj.Exponent.isintegral()
                            res = res + "^" + string(obj.Exponent);
                        else
                            res = res + "^(" + string(obj.Exponent) + ")";
                        end
                    end
                end
            end
        end
    end
end
