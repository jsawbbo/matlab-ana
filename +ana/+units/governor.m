classdef governor
    %ana.units.governor     Summary of this class goes here
    %
    %   Detailed explanation goes here
    %

    %% PUBLIC
    methods
        function obj = governor()
            %GOVERNOR       Create an instance of this class.
        end

        function res = isstandard(obj)
            %ISSTANDARD         Conforms to SI standard.
            %
            arguments
                obj (1,1) ana.units.governor
            end
            res = true;
        end

        function res = iscompatible(obj)
            %ISCOMPATIBLE       Is SI standards compatible.
            %
            %  A compatible term or unit is "computable" within the ANA
            %  framework. 
            %
            arguments
                obj (1,1) ana.units.governor
            end
            res = true;
        end

        function value = forward(obj,value)
            %FORWARD        Convert value from the terms to internally stored representation.
            %
            %   FIXME
            %
            arguments
                obj (1,1) ana.units.governor
                value {mustBeNumeric}
            end
        end

        function value = inverse(obj,value)
            %FORWARD        Convert value from internally stored to the terms representation.
            %
            %   FIXME
            %
            arguments
                obj (1,1) ana.units.governor
                value {mustBeNumeric}
            end
        end
    end
end
