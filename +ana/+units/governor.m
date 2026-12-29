classdef governor
    %ana.units.governor     Unit-specific behavior of an elementary unit.
    %
    %   The governor is intended to encapsulate unit-specific behavior
    %   for the arithmetic and syntactic handling of units, including
    %   numerical transformations, consistency checks and restrictions
    %   on prefixes, exponents and annotations where applicable.
    %   The full scope of these responsibilities is still under development.
    %
    %   The concrete base governor implements identity transformation.
    %   Subclasses can provide different transformations or indicate that
    %   a recognized unit cannot currently be used in ANA arithmetic.
    %   Transformations concern the unprefixed unit at exponent one;
    %   general prefix and exponent handling belongs to term/unit,
    %   while unit-specific restrictions may be governed separately.
    %   SCALE and OFFSET describe the affine map used by unit.as(): the
    %   unprefixed value x maps to SCALE*x+OFFSET in the ANA basis.
    %   FORWARD and INVERSE expose the elementary transformation directly.
    %   A governor that cannot yet supply this conversion must report false
    %   from ISCOMPATIBLE. SI classification is informative and independent
    %   of compatibility.
    %
    %   See also ana.units.governors.affine, ana.units.governors.opaque.
    %

    %% PROPERTIES
    properties (SetAccess = immutable)
        SI (1,1) ana.units.si.type = ana.units.si.type.Other
    end

    %% PUBLIC
    methods
        function obj = governor(options)
            %GOVERNOR   Construct an identity governor with optional SI class.
            arguments
                options.SI (1,1) ana.units.si.type = ana.units.si.type.Other
            end

            obj.SI = options.SI;
        end

        function check(obj,terms,index)
            %CHECK   Check a term in the context of a unit expression.
            %
            %   Default implementation imposes no restrictions. Subclasses
            %   may reject inconsistent terms by raising an exception.
            %   Not yet dispatched by the term or unit constructors.
            arguments
                obj (1,1) ana.units.governor
                terms (1,:) ana.units.term
                index (1,1) double {mustBeInteger,mustBePositive} = 1
            end
        end

        function res = iscompatible(obj)
            %ISCOMPATIBLE   Indicate compatibility with ANA arithmetic.
            %
            %   This predicate is independent of SI membership. The base
            %   governor returns true. Compatible governors supply a
            %   positive finite scale and finite real offset.
            %   See also ana.units.unit.iscompatible.
            %
            arguments
                obj (1,1) ana.units.governor
            end
            res = true;
        end

        function res = scale(obj)
            %SCALE   Multiplicative coefficient in the ANA conversion basis.
            %   The base governor returns one.
            arguments
                obj (1,1) ana.units.governor
            end
            res = 1;
        end

        function res = offset(obj)
            %OFFSET   Additive displacement in the ANA conversion basis.
            arguments
                obj (1,1) ana.units.governor
            end
            res = 0;
        end

        function value = forward(obj,value)
            %FORWARD   Transform values to the ANA conversion basis.
            %
            %   The base governor returns the input unchanged.
            %
            arguments
                obj (1,1) ana.units.governor
                value {mustBeNumeric}
            end
        end

        function value = inverse(obj,value)
            %INVERSE   Transform values from the ANA basis to the unit.
            %
            %   The base governor returns the input unchanged.
            %
            arguments
                obj (1,1) ana.units.governor
                value {mustBeNumeric}
            end
        end
    end
end
