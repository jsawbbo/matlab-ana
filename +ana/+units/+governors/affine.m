classdef affine < ana.units.governor
    %ana.units.governors.affine   Affine transformation of unit values.
    %
    %   FORWARD maps x to A*x+B in the ANA conversion basis; INVERSE
    %   maps y to (y-B)/A. Transformations are element-wise and apply
    %   to unprefixed units at exponent one. B=0 gives pure scaling.
    %   Numerical unit conversion requires a positive finite real scale
    %   and a finite real offset; ISCOMPATIBLE checks this constraint.
    %   SCALE and OFFSET expose A and B to unit.as(), which accounts for
    %   prefixes and unit powers and combines source/target conversions.
    %
    %   See also ana.units.governor.
    %

    %% PROPERTIES
    properties
        A (1,1) double = 1          % Factor
        B (1,1) double = 0          % Offset
    end

    %% PUBLIC
    methods
        function obj = affine(A,B,options)
            %AFFINE   Construct a governor with scale A and offset B (default 0).
            %   SI optionally specifies its informative classification.
            arguments
                A (1,1) double
                B (1,1) double = 0
                options.SI (1,1) ana.units.si.type = ana.units.si.type.Other
            end

            obj@ana.units.governor(SI = options.SI);

            obj.A = A;
            obj.B = B;
        end

        function res = iscompatible(obj)
            %ISCOMPATIBLE   Test whether the affine coefficients support unit conversion.
            arguments
                obj (1,1) ana.units.governors.affine
            end
            res = isreal(obj.A) && isfinite(obj.A) && obj.A > 0 && ...
                isreal(obj.B) && isfinite(obj.B);
        end

        function res = scale(obj)
            %SCALE   Multiplicative coefficient A in the ANA basis.
            arguments
                obj (1,1) ana.units.governor
            end
            res = obj.A;
        end

        function res = offset(obj)
            %OFFSET   Additive displacement in the ANA conversion basis.
            arguments
                obj (1,1) ana.units.governors.affine
            end
            res = obj.B;
        end

        function value = forward(obj,value)
            %FORWARD   Apply the affine transformation element-wise.
            arguments
                obj (1,1) ana.units.governors.affine
                value {mustBeNumeric}
            end

            value = obj.A .* value + obj.B;
        end

        function value = inverse(obj,value)
            %INVERSE   Undo the affine transformation element-wise.
            arguments
                obj (1,1) ana.units.governors.affine
                value {mustBeNumeric}
            end

            value = (value - obj.B) ./ obj.A;
        end
    end
end
