classdef opaque < ana.units.governor
    %ana.units.governors.opaque   Represent a unit without conversion.
    %
    %   Opaque units can be recognized and formatted like ordinary terms,
    %   but no numerical conversion is defined. Both transformation
    %   methods raise ANA:Units:IncompatibleUnit. This allows metadata
    %   representation independently of computational support. Inherited
    %   SCALE and OFFSET are placeholders, not conversion coefficients;
    %   ISCOMPATIBLE is false and unit.as() rejects the conversion.
    %   A catalog supplement may replace an opaque term with a specialized
    %   governor when its conversion semantics are implemented.
    %
    %   See also ana.units.governor.
    %

    %% PUBLIC
    methods
        function obj = opaque(options)
            %OPAQUE   Construct an opaque governor with optional SI class.
            arguments
                options.SI (1,1) ana.units.si.type = ana.units.si.type.Other
            end

            obj@ana.units.governor(SI = options.SI);
        end

        function res = isstandard(obj)
            %ISSTANDARD   Legacy predicate; always false for this subclass.
            %   Use SI for the informative classification.
            arguments
                obj (1,1) ana.units.governors.opaque
            end
            res = false;
        end

        function res = iscompatible(obj)
            %ISCOMPATIBLE   Return false because conversion is unavailable.
            arguments
                obj (1,1) ana.units.governors.opaque
            end
            res = false;
        end

        function value = forward(obj,value)
            %FORWARD   Raise an exception: conversion is unavailable.
            arguments
                obj (1,1) ana.units.governors.opaque
                value {mustBeNumeric}
            end

            error("ANA:Units:IncompatibleUnit", "No numerical conversion is defined for this unit.")
        end

        function value = inverse(obj,value)
            %INVERSE   Raise an exception: conversion is unavailable.
            arguments
                obj (1,1) ana.units.governors.opaque
                value {mustBeNumeric}
            end

            error("ANA:Units:IncompatibleUnit", "No numerical conversion is defined for this unit.")
        end
    end
end
