classdef governor
    %ana.units.governor     Summary of this class goes here
    %
    %   Detailed explanation goes here
    %

    %% PROPERTIES
    properties (SetAccess = immutable)
        SI (1,1) ana.units.si.type = ana.units.si.type.Other
    end

    %% PUBLIC
    methods
        function obj = governor(options)
            %GOVERNOR       Create an instance of this class.
            arguments
                options.SI (1,1) ana.units.si.type = ana.units.si.type.Other
            end

            obj.SI = options.SI;
        end

        function check(obj,term)
            %CHECK    Check the consistency of a unit term.
            %
            arguments
                obj (1,1) ana.units.governor
                term (1,1) ana.units.term
            end
        end

        function res = iscompatible(obj)
            %ISCOMPATIBLE       Is SI standards compatible.
            %
            %  "Compatibility" ensures that units can be used with arithmetic operations 
            %  within the ana.units framework. 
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
