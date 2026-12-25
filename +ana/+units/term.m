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
        Exponent (1,1) double = 1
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
            %   FIXME
            %
            arguments
                str (1,1) string
                options.Exponent (1,1) double = 1
            end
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
                options.Exponent (1,1) double = 1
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
                    if obj.Exponent == fix(obj.Exponent)
                        res = res + ana.unicode.superscript(obj.Exponent);
                    elseif obj.Exponent+0.5 == fix(obj.Exponent+0.5)
                        res = "√" + res;
                        e = round(2*obj.Exponent);
                        if e ~= 1
                            res = res + ana.unicode.superscript(e);
                        end
                    elseif options.HTML
                        res = string(obj.Prefix,Unicode=true) + string(obj,Unicode=false,HTML=true);
                    else    
                        res = string(obj,Unicode=false);
                    end
                else
                    [num,den] = rat(obj.Exponent);

                    num = string(num);
                    if den == 1
                        den = "";
                    else
                        den = "/" + string(den);
                    end

                    if options.HTML
                        res = res + "<sup>" + num + den + "</sup>";
                    else
                        if isequal(den,"")
                            res = res + "^" + num;
                        else
                            res = res + "^(" + num + den + ")";
                        end
                    end
                end
            end
        end
    end
end
