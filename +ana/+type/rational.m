classdef rational
    %ana.type.rational      Summary of this class goes here
    %
    %   Detailed explanation goes here
    %

    %% PROPERTIES
    properties(SetAccess=immutable)
        Numerator
        Denominator
    end

    %% OPERATORS
    methods
    end

    %% PUBLIC
    methods
        function obj = rational(num,den,options)
            %RATIONAL Construct an instance of this class
            %
            %   Detailed explanation goes here
            %
            arguments
                num (1,1) {mustBeNumeric}
                den {mustBeNumeric,mustBeScalarOrEmpty} = []
                options.Tolerance (1,1) {mustBeNumeric} = 1e-6
            end
            
            if isempty(den)
                [num,den] = rat(num, options.Tolerance);
            end

            obj.Numerator = num;
            obj.Denominator = den;
        end

        function res = double(obj)
            arguments
                obj ana.type.rational
            end
            res = obj.Numerator / obj.Denominator;
        end
    end
end