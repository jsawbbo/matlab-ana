classdef quantity
    %ana.units.quantity   Numerical value with a unit (under development).
    %
    %   Intended to preserve a quantity's unit representation and provide
    %   numerical conversion and dimensionally consistent arithmetic where
    %   supported. Value and unit storage are not yet implemented.
    %
    %   See also ana.units.unit, ana.units.term.
    %

    %% PROPERTIES
    properties
        Value (:,1) double
        Unit (1,1) ana.units.unit = ana.units.unit();
    end

    %% PUBLIC
    methods
        function obj = quantity(value,unit)
            %QUANTITY   Construct an empty quantity placeholder.
            %
            arguments
                value 
                unit = []
            end
        end
    end
end