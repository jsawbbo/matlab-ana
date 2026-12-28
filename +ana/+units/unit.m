classdef unit
    %ana.units.unit     Compound physical unit (under development).
    %
    %   Intended to represent products, quotients and powers of elementary
    %   terms independently of numerical values. Parsing, serialization,
    %   dimensional reduction and arithmetic are not yet implemented.
    %
    %   See also ana.units.term, ana.units.quantity.
    %

    %% PROPERTIES
    properties (SetAccess = protected)
        Terms (1,:) ana.units.term = ana.units.term.empty(1,0)
    end

    properties (Dependent, SetAccess = private)
        Dimension
    end

    methods
        function res = get.Dimension(obj)
            res = ana.units.dimension();

            for term = obj.Terms
                res = res * (term.Dimension ^ term.Exponent);
            end
        end
    end

    %% PARSER
    methods(Static)
        function [terms,len] = parse(str)
            %PARSE      Parse a string into terms.
            arguments
                str (1,:) char
            end

            pos = 1;
            len = numel(str);

            terms = ana.units.term.empty(1,0);
            if len == 0
                return
            end

            exponent = ana.type.rational(1,1);
            while pos <= len
                [part,partlen] = ana.units.term.parse(str(pos:end),Exponent=exponent);
                if partlen == 0
                    break
                end

                terms(end+1) = part;
                pos = pos + partlen;

                if pos > len
                    break;
                end

                switch (str(pos))
                    case {'*','·','⋅','×',...
                            ' ',ana.unicode.symbol.space.thin,...
                            ana.unicode.symbol.space.nonbreaking,...
                            ana.unicode.symbol.space.narrownonbreaking}
                        pos = pos + 1;
                    case {'/'}
                        exponent = ana.type.rational(-1,1);
                        pos = pos + 1;
                    case {'('}
                        FIXME()
                    case {')'}
                        FIXME()
                    otherwise
                        break;
                end
            end

            len = pos;
        end
    end

    %% OPERATORS
    methods
    end
    
    %% PUBLIC
    methods
        function obj = unit(varargin)
            %UNIT   Construct an empty unit placeholder.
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
                obj.Terms = ana.units.term();
            elseif nargin == 1
                term = varargin{1};
                if ischar(term) || isstring(term)
                    obj.Terms = obj.parse(term);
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
            %STRING     Convert a unit term to its string representation.
            %
            %   FIXME
            %
            arguments
                obj (1,1) ana.units.unit
                options.Style (1,1) string {mustBeMember(options.Style, ...
                    ["Unicode","ASCII","HTML"])} = ana.default.UnitStyle
                options.Fraction (1,1) logical = false %TODO implement
            end

            res = "";

            if options.Style == "ASCII"
                mul = "*";
            else
                mul = "·";
            end

            N = numel(obj.Terms);
            switch (N)
                case 0
                case 1
                    res = string(obj.Terms, Style = options.Style);
                otherwise
                    for k = 1:N-1
                        res = res + string(obj.Terms(k), Style = options.Style) + mul;
                    end
                    res = res + string(obj.Terms(N), Style = options.Style);
            end
        end
    end
end