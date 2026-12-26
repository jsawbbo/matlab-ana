classdef opaque < ana.units.governor
    %ana.units.governors.opaque     Summary of this class goes here
    %
    %   Detailed explanation goes here
    %

    %% PUBLIC
    methods
        function obj = opaque(options)
            arguments
                options.SI (1,1) ana.units.si.type = ana.units.si.type.Other
            end

            obj@ana.units.governor(SI = options.SI);
        end

        function res = isstandard(obj)
            arguments
                obj (1,1) ana.units.governors.opaque
            end
            res = false;
        end

        function res = iscompatible(obj)
            arguments
                obj (1,1) ana.units.governors.opaque
            end
            res = false;
        end

        function value = forward(obj,value)
            arguments
                obj (1,1) ana.units.governors.opaque
                value {mustBeNumeric}
            end

            error("ANA:Units:IncompatibleUnit", "No numerical conversion is defined for this unit.")
        end

        function value = inverse(obj,value)
            arguments
                obj (1,1) ana.units.governors.opaque
                value {mustBeNumeric}
            end

            error("ANA:Units:IncompatibleUnit", "No numerical conversion is defined for this unit.")
        end
    end
end
