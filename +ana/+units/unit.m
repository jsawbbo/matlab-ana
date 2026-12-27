classdef unit
    %ana.units.unit     Compound physical unit (under development).
    %
    %   Intended to represent products, quotients and powers of elementary
    %   terms independently of numerical values. Parsing, serialization,
    %   dimensional reduction and arithmetic are not yet implemented.
    %
    %   See also ana.units.term, ana.units.quantity.
    %

    %% PROPERTIES
    properties (SetAccess = protected)
        Terms (1,:) ana.units.term = ana.units.term.empty(1,0)
    end

    properties (Dependent, SetAccess = private)
        Dimension
    end

    methods
        function res = get.Dimension(obj)
            res = ana.units.dimension();

            for term = obj.Terms
                res = res * (term.Dimension ^ term.Exponent);
            end
        end
    end

    %% PUBLIC
    methods
        function obj = unit()
            %UNIT   Construct an empty unit placeholder.
            %
        end
    end
end