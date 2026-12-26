classdef affine < ana.units.governor
    %ana.units.governors.affine         Summary of this class goes here
    %
    %   Detailed explanation goes here
    %

    %% PROPERTIES
    properties
        A (1,1) double = 1          % Factor
        B (1,1) double = 0          % Offset
    end

    %% PUBLIC
    methods
        function obj = affine(A,B,options)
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
            arguments
                obj (1,1) ana.units.governors.affine
            end
            res = true;
        end

        function value = forward(obj,value)
            arguments
                obj (1,1) ana.units.governors.affine
                value {mustBeNumeric}
            end

            value = obj.A .* value + obj.B;
        end

        function value = inverse(obj,value)
            arguments
                obj (1,1) ana.units.governors.affine
                value {mustBeNumeric}
            end

            value = (value - obj.B) ./ obj.A;
        end
    end
end
