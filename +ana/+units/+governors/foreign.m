classdef forgein < ana.utils.governor
    %ana.units.governors.foreign    Summary of this class goes here
    %
    %   Detailed explanation goes here
    %

    %% PUBLIC
    methods
        function res = isstandard(obj)
            arguments
                obj (1,1) ana.units.governors.foreign
            end
            res = false;
        end

        function res = iscompatible(obj)
            arguments
                obj (1,1) ana.units.governors.foreign
            end
            res = false;
        end

        function value = forward(obj,value)
            arguments
                obj (1,1) ana.units.governor.foreign
                value {mustBeNumeric}
            end

            error("ANA:Units:IncompatibleUnit", "FIXME")
        end

        function value = inverse(obj,value)
            arguments
                obj (1,1) ana.units.governor.foreign
                value {mustBeNumeric}
            end

            error("ANA:Units:IncompatibleUnit", "FIXME")
        end
    end
end
